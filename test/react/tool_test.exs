defmodule ReAct.ToolTest do
  use ExUnit.Case, async: true

  # A minimal in-test tool for testing the behaviour itself
  defmodule EchoTool do
    @behaviour ReAct.Tool

    @impl ReAct.Tool
    def name, do: "echo"

    @impl ReAct.Tool
    def description, do: "Echoes the input back"

    @impl ReAct.Tool
    def parameters do
      [
        %{name: "message", type: "string", description: "Message to echo", required: true},
        %{name: "prefix", type: "string", description: "Optional prefix", required: false}
      ]
    end

    @impl ReAct.Tool
    def run(%{"message" => msg} = params, _context) do
      prefix = Map.get(params, "prefix", "")
      {:ok, "#{prefix}#{msg}"}
    end
  end

  describe "behaviour callbacks" do
    test "name/0 returns a string" do
      assert EchoTool.name() == "echo"
    end

    test "description/0 returns a string" do
      assert is_binary(EchoTool.description())
    end

    test "parameters/0 returns a list of maps" do
      params = EchoTool.parameters()
      assert is_list(params)
      assert Enum.all?(params, &is_map/1)
    end

    test "run/2 returns ok tuple" do
      assert {:ok, "hello"} = EchoTool.run(%{"message" => "hello"}, %{})
    end

    test "run/2 uses optional params" do
      assert {:ok, ">> hello"} = EchoTool.run(%{"message" => "hello", "prefix" => ">> "}, %{})
    end
  end

  describe "implements?/1" do
    test "returns true for a module implementing the behaviour" do
      assert ReAct.Tool.implements?(EchoTool)
    end

    test "returns false for a module that does not implement the behaviour" do
      refute ReAct.Tool.implements?(String)
    end

    test "returns false for a non-existent module" do
      refute ReAct.Tool.implements?(NonExistent.Module)
    end
  end

  describe "all_in/1" do
    test "filters to only modules implementing the behaviour" do
      modules = [EchoTool, String, Enum]
      assert ReAct.Tool.all_in(modules) == [EchoTool]
    end

    test "returns empty list when no module implements the behaviour" do
      assert ReAct.Tool.all_in([String, Enum]) == []
    end

    test "returns all when all implement the behaviour" do
      modules = [ReAct.Tools.ReadFile, ReAct.Tools.WriteFile]
      assert ReAct.Tool.all_in(modules) == modules
    end
  end

  describe "to_anthropic_schema/1" do
    setup do
      schema = ReAct.Tool.to_anthropic_schema(EchoTool)
      {:ok, schema: schema}
    end

    test "has correct name", %{schema: schema} do
      assert schema.name == "echo"
    end

    test "has description", %{schema: schema} do
      assert is_binary(schema.description)
    end

    test "input_schema is an object", %{schema: schema} do
      assert schema.input_schema.type == "object"
    end

    test "required only includes required params", %{schema: schema} do
      assert schema.input_schema.required == ["message"]
    end

    test "properties includes all params", %{schema: schema} do
      assert Map.has_key?(schema.input_schema.properties, "message")
      assert Map.has_key?(schema.input_schema.properties, "prefix")
    end

    test "property has type and description", %{schema: schema} do
      msg_prop = schema.input_schema.properties["message"]
      assert msg_prop.type == "string"
      assert is_binary(msg_prop.description)
    end

    test "property does not include :required or :name keys", %{schema: schema} do
      msg_prop = schema.input_schema.properties["message"]
      refute Map.has_key?(msg_prop, :required)
      refute Map.has_key?(msg_prop, :name)
    end
  end

  describe "to_openai_schema/1" do
    setup do
      schema = ReAct.Tool.to_openai_schema(EchoTool)
      {:ok, schema: schema}
    end

    test "top-level type is 'function'", %{schema: schema} do
      assert schema.type == "function"
    end

    test "has function key", %{schema: schema} do
      assert is_map(schema.function)
    end

    test "function name matches tool name", %{schema: schema} do
      assert schema.function.name == "echo"
    end

    test "parameters is an object", %{schema: schema} do
      assert schema.function.parameters.type == "object"
    end

    test "required only includes required params", %{schema: schema} do
      assert schema.function.parameters.required == ["message"]
    end

    test "properties includes all params", %{schema: schema} do
      props = schema.function.parameters.properties
      assert Map.has_key?(props, "message")
      assert Map.has_key?(props, "prefix")
    end
  end
end
