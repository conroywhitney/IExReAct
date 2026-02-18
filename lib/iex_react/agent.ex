defmodule IExReAct.Agent do
  @moduledoc """
  GenServer holding model, tools, and conversation history for a named agent.

  Multiple agents can run simultaneously, each identified by a name registered
  via `IExReAct.Registry`.

  ## Examples

      {:ok, _pid} = IExReAct.Agent.start_link(name: :default)
      IExReAct.Agent.chat(:default, "hello")
      IExReAct.Agent.history(:default)
      IExReAct.Agent.clear(:default)
  """

  use GenServer

  alias Jido.AI.Model
  alias Jido.AI.Prompt

  @default_model "claude-opus-4-5-20251101"
  @default_timeout 30_000

  @base_prompt """
  You are a helpful assistant with access to safe file, URL, and shell tools.
  You can read, write, and list files within the vault directory.
  You can fetch content from allowlisted URLs (github.com, hexdocs.pm, etc.).
  You can execute shell commands (ls, cat, grep, etc.) in a sandboxed environment.
  """

  # -- Public API --

  @doc """
  Starts a named agent under the Registry.

  Options:
    - `:name` - atom name for the agent (required)
    - `:model` - model string (default: #{@default_model})
  """
  def start_link(opts) do
    name = Keyword.fetch!(opts, :name)
    GenServer.start_link(__MODULE__, opts, name: via(name))
  end

  @doc "Sends a chat message to the named agent."
  def chat(name, message, opts \\ []) do
    GenServer.call(via(name), {:chat, message, opts}, chat_timeout(opts))
  end

  @doc "Returns the conversation history for the named agent."
  def history(name) do
    GenServer.call(via(name), :history)
  end

  @doc "Clears conversation history for the named agent."
  def clear(name) do
    GenServer.call(via(name), :clear)
  end

  # -- GenServer callbacks --

  @impl true
  def init(opts) do
    model_name = Keyword.get(opts, :model, @default_model)

    case Model.from({:anthropic, model: model_name}) do
      {:ok, model} ->
        {:ok,
         %{
           model: model,
           tools: IExReAct.Actions.all(),
           history: []
         }}

      {:error, reason} ->
        {:stop, reason}
    end
  end

  @impl true
  def handle_call({:chat, message, opts}, _from, state) do
    timeout = Keyword.get(opts, :timeout, @default_timeout)

    prompt = Prompt.new(:user, @base_prompt <> "\n\n" <> message)

    params = %{
      model: state.model,
      prompt: prompt,
      tools: state.tools,
      verbose: Keyword.get(opts, :verbose, false)
    }

    result =
      Jido.Exec.run(
        Jido.AI.Actions.Langchain.ToolResponse,
        params,
        %{},
        timeout: timeout
      )

    case result do
      {:ok, %{result: text}} ->
        IO.puts(format_response(text))
        {:reply, :ok, state}

      {:ok, text} ->
        IO.puts(format_response(text))
        {:reply, :ok, state}

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  @impl true
  def handle_call(:history, _from, state) do
    {:reply, {:ok, state.history}, state}
  end

  @impl true
  def handle_call(:clear, _from, state) do
    {:reply, :ok, %{state | history: []}}
  end

  # -- Helpers --

  defp via(name) do
    {:via, Registry, {IExReAct.Registry, name}}
  end

  defp chat_timeout(opts) do
    # Add a buffer so the GenServer timeout doesn't fire before the inner one
    Keyword.get(opts, :timeout, @default_timeout) + 5_000
  end

  defp format_response(response) when is_binary(response), do: response
  defp format_response(response), do: inspect(response, pretty: true)
end
