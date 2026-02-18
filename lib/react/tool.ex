defmodule ReAct.Tool do
  @moduledoc """
  Behaviour for ReAct agent tools.

  Each tool module implements four callbacks:
  - `name/0` — unique string identifier used in LLM tool calls
  - `description/0` — human/LLM-readable description of what the tool does
  - `parameters/0` — list of parameter schemas (JSON Schema-compatible maps)
  - `run/2` — executes the tool given params and context maps

  ## Defining a tool

      defmodule MyTool do
        @behaviour ReAct.Tool

        @impl ReAct.Tool
        def name, do: "my_tool"

        @impl ReAct.Tool
        def description, do: "Does something useful"

        @impl ReAct.Tool
        def parameters do
          [%{name: "input", type: "string", description: "The input value", required: true}]
        end

        @impl ReAct.Tool
        def run(%{"input" => input}, _context) do
          {:ok, "processed: \#{input}"}
        end
      end

  ## LLM Schema Generation

  Use `ReAct.Tool.to_anthropic_schema/1` or `ReAct.Tool.to_openai_schema/1` to generate
  the format expected by the respective LLM APIs.

  ## Tool Discovery

  Use `ReAct.Tool.all_in/1` to filter a list of modules to those implementing this behaviour.
  """

  @doc "Returns the unique string name of this tool."
  @callback name() :: String.t()

  @doc "Returns a human/LLM-readable description of this tool."
  @callback description() :: String.t()

  @doc """
  Returns a list of parameter schemas. Each map should have at minimum:
  - `:name` (string) — parameter name
  - `:type` (string) — JSON Schema type (\"string\", \"integer\", \"boolean\", etc.)
  - `:description` (string) — what this parameter does
  - `:required` (boolean) — whether the parameter is required
  """
  @callback parameters() :: [map()]

  @doc """
  Executes the tool. Params is a string-keyed map of the provided arguments.
  Context is an arbitrary map passed by the caller (may be empty).
  """
  @callback run(params :: map(), context :: map()) :: {:ok, term()} | {:error, term()}

  @doc """
  Returns all modules from the given list that implement the `ReAct.Tool` behaviour.
  """
  @spec all_in([module()]) :: [module()]
  def all_in(modules) when is_list(modules) do
    Enum.filter(modules, &implements?/1)
  end

  @doc """
  Checks if a module implements the `ReAct.Tool` behaviour.
  """
  @spec implements?(module()) :: boolean()
  def implements?(module) do
    behaviours =
      module.module_info(:attributes)
      |> Keyword.get_values(:behaviour)
      |> List.flatten()

    ReAct.Tool in behaviours
  rescue
    _ -> false
  end

  @doc """
  Converts a tool module's callbacks into an Anthropic tool schema map.

  ## Example

      ReAct.Tool.to_anthropic_schema(MyTool)
      # => %{
      #   name: "my_tool",
      #   description: "Does something useful",
      #   input_schema: %{
      #     type: "object",
      #     properties: %{"input" => %{type: "string", description: "The input value"}},
      #     required: ["input"]
      #   }
      # }
  """
  @spec to_anthropic_schema(module()) :: map()
  def to_anthropic_schema(tool_module) do
    params = tool_module.parameters()
    {properties, required} = build_properties_and_required(params)

    %{
      name: tool_module.name(),
      description: tool_module.description(),
      input_schema: %{
        type: "object",
        properties: properties,
        required: required
      }
    }
  end

  @doc """
  Converts a tool module's callbacks into an OpenAI/compatible tool schema map.

  ## Example

      ReAct.Tool.to_openai_schema(MyTool)
      # => %{
      #   type: "function",
      #   function: %{
      #     name: "my_tool",
      #     description: "Does something useful",
      #     parameters: %{
      #       type: "object",
      #       properties: %{"input" => %{type: "string", description: "The input value"}},
      #       required: ["input"]
      #     }
      #   }
      # }
  """
  @spec to_openai_schema(module()) :: map()
  def to_openai_schema(tool_module) do
    params = tool_module.parameters()
    {properties, required} = build_properties_and_required(params)

    %{
      type: "function",
      function: %{
        name: tool_module.name(),
        description: tool_module.description(),
        parameters: %{
          type: "object",
          properties: properties,
          required: required
        }
      }
    }
  end

  # Builds a {properties_map, required_names_list} tuple from the parameters list.
  defp build_properties_and_required(params) do
    properties =
      Map.new(params, fn param ->
        prop =
          param
          |> Map.take([:type, :description, :enum, :items])
          |> Enum.reject(fn {_, v} -> is_nil(v) end)
          |> Map.new()

        {to_string(param.name), prop}
      end)

    required =
      params
      |> Enum.filter(& &1[:required])
      |> Enum.map(&to_string(&1.name))

    {properties, required}
  end
end
