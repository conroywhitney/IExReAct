defmodule ReAct.LLM.Anthropic do
  @moduledoc """
  `ReAct.LLM` adapter that delegates to the existing Jido AI / LangChain path.

  This keeps the current Anthropic integration working while allowing the rest
  of the system to depend only on the `ReAct.LLM` behaviour.
  """

  @behaviour ReAct.LLM

  alias Jido.AI.Model
  alias Jido.AI.Prompt

  @default_model "claude-opus-4-5-20251101"

  @impl ReAct.LLM
  def default_model, do: @default_model

  @impl ReAct.LLM
  def to_tool_schema(action_module) when is_atom(action_module) do
    tool = action_module.to_tool()

    %{
      name: tool.name,
      description: tool.description,
      input_schema: tool.parameters_schema
    }
  end

  @impl ReAct.LLM
  def chat(messages, tools, opts) do
    model_name = Keyword.get(opts, :model, @default_model)
    timeout = Keyword.get(opts, :timeout, 30_000)
    temperature = Keyword.get(opts, :temperature, 0.7)
    verbose = Keyword.get(opts, :verbose, false)

    with {:ok, model} <- Model.from({:anthropic, model: model_name}),
         {:ok, prompt} <- build_prompt(messages) do
      params = %{
        model: model,
        prompt: prompt,
        tools: tools,
        temperature: temperature,
        verbose: verbose
      }

      case Jido.Exec.run(
             Jido.AI.Actions.Langchain.ToolResponse,
             params,
             %{},
             timeout: timeout
           ) do
        {:ok, %{result: content, tool_results: tool_calls}} ->
          {:ok, %{content: content, tool_calls: normalise_tool_calls(tool_calls)}}

        {:ok, %{result: content}} ->
          {:ok, %{content: content, tool_calls: []}}

        {:ok, result} ->
          {:ok, %{content: inspect(result), tool_calls: []}}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Private helpers
  # ---------------------------------------------------------------------------

  defp build_prompt(messages) do
    case messages do
      [] ->
        {:error, :empty_messages}

      [first | _] = all ->
        # Use the first message as the seed role; append the rest.
        base = Prompt.new(first.role, first.content)

        prompt =
          Enum.reduce(tl(all), base, fn msg, acc ->
            entry = %{role: msg.role, content: msg.content, engine: :none}
            %{acc | messages: acc.messages ++ [entry]}
          end)

        {:ok, prompt}
    end
  end

  defp normalise_tool_calls(tool_results) when is_list(tool_results) do
    Enum.map(tool_results, fn
      %{name: name, arguments: args} -> %{name: name, arguments: args || %{}}
      other -> other
    end)
  end

  defp normalise_tool_calls(_), do: []
end
