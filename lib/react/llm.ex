defmodule ReAct.LLM do
  @moduledoc """
  Behaviour for LLM provider adapters used by the ReAct agent loop.

  Implement this behaviour to plug in any LLM backend (Anthropic, OpenRouter,
  Ollama, etc.) without changing agent logic.

  ## Callbacks

  - `chat/3` — send a list of messages (with optional tools) and return a
    structured response.
  - `default_model/0` — the model identifier used when none is supplied by the
    caller.
  - `to_tool_schema/1` — convert a Jido.Action module into the provider-specific
    tool/function-calling schema map.

  ## Response shape

  `chat/3` must return either:

      {:ok, %{content: binary(), tool_calls: list(tool_call())}}

  or

      {:error, term()}

  A `tool_call` is a plain map with at least the keys `:name` (binary) and
  `:arguments` (map).
  """

  @type message :: %{role: :system | :user | :assistant, content: binary()}
  @type tool_call :: %{name: binary(), arguments: map()}
  @type response :: %{content: binary() | nil, tool_calls: [tool_call()]}

  @doc """
  Send `messages` to the LLM, optionally advertising `tools` the model may
  invoke.  `opts` is a keyword list of provider-specific overrides such as
  `:model`, `:temperature`, `:max_tokens`, `:timeout`, etc.

  Returns `{:ok, response}` or `{:error, reason}`.
  """
  @callback chat(messages :: [message()], tools :: [module()], opts :: keyword()) ::
              {:ok, response()} | {:error, term()}

  @doc """
  Return the default model identifier string for this provider.
  """
  @callback default_model() :: binary()

  @doc """
  Convert a Jido.Action module into the tool/function schema map expected by
  this provider.  The returned map is provider-specific (e.g. Anthropic uses
  `%{name: …, description: …, input_schema: …}`).
  """
  @callback to_tool_schema(action_module :: module()) :: map()

  @doc """
  Returns the configured LLM adapter module.  Reads `config :iex_react,
  :llm_provider` and falls back to `ReAct.LLM.Anthropic`.
  """
  @spec adapter() :: module()
  def adapter do
    Application.get_env(:iex_react, :llm_provider, ReAct.LLM.Anthropic)
  end
end
