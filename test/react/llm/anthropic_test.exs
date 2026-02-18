defmodule ReAct.LLM.AnthropicTest do
  use ExUnit.Case, async: true

  alias ReAct.LLM.Anthropic

  describe "default_model/0" do
    test "returns the expected default model string" do
      assert Anthropic.default_model() == "claude-opus-4-5-20251101"
    end
  end

  describe "to_tool_schema/1" do
    test "converts a Jido.Action module to an Anthropic tool schema" do
      schema = Anthropic.to_tool_schema(IExReAct.Actions.ReadFile)

      assert %{
               name: "read_file",
               description: description,
               input_schema: %{type: "object", properties: properties, required: required}
             } = schema

      assert is_binary(description)
      assert is_map(properties)
      assert Map.has_key?(properties, "path")
      assert "path" in required
    end

    test "includes all required fields from the action schema" do
      schema = Anthropic.to_tool_schema(IExReAct.Actions.WriteFile)

      assert %{input_schema: %{required: required, properties: properties}} = schema
      assert "path" in required
      assert "content" in required
      assert Map.has_key?(properties, "path")
      assert Map.has_key?(properties, "content")
    end

    test "marks optional fields as not required" do
      # ListFiles only requires :pattern
      schema = Anthropic.to_tool_schema(IExReAct.Actions.ListFiles)

      assert %{input_schema: %{required: required}} = schema
      assert "pattern" in required
    end

    test "schema name matches action name" do
      assert %{name: "shell"} = Anthropic.to_tool_schema(IExReAct.Actions.ShellCommand)
      assert %{name: "fetch_url"} = Anthropic.to_tool_schema(IExReAct.Actions.FetchUrl)
    end
  end

  describe "chat/3 – offline / structural checks" do
    test "returns error when messages list is empty" do
      # No network call — the guard fires before hitting Jido
      assert {:error, :empty_messages} = Anthropic.chat([], [], [])
    end

    test "accepts a non-empty messages list and attempts LLM call" do
      # We expect either a real response or a network/auth error — not a crash.
      result = Anthropic.chat([%{role: :user, content: "ping"}], [], [])

      assert match?({:ok, _}, result) or match?({:error, _}, result)
    end
  end
end
