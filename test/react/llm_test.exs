defmodule ReAct.LLMTest do
  use ExUnit.Case, async: true

  @moduledoc """
  Tests for the ReAct.LLM behaviour module itself (not any specific adapter).
  """

  describe "adapter/0" do
    test "returns ReAct.LLM.Anthropic by default" do
      assert ReAct.LLM.adapter() == ReAct.LLM.Anthropic
    end

    test "returns the configured provider when set" do
      Application.put_env(:iex_react, :llm_provider, ReAct.LLM.Stub)

      assert ReAct.LLM.adapter() == ReAct.LLM.Stub
    after
      Application.delete_env(:iex_react, :llm_provider)
    end
  end

  describe "behaviour callbacks" do
    test "ReAct.LLM.Anthropic implements the behaviour" do
      assert function_exported?(ReAct.LLM.Anthropic, :chat, 3)
      assert function_exported?(ReAct.LLM.Anthropic, :default_model, 0)
      assert function_exported?(ReAct.LLM.Anthropic, :to_tool_schema, 1)
    end
  end
end
