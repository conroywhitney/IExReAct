defmodule ReAct.Tools.ListFiles do
  @moduledoc "Tool for listing files in the vault directory."

  @behaviour ReAct.Tool

  alias IExReAct.SafeToolsSkill

  @impl ReAct.Tool
  def name, do: "list_files"

  @impl ReAct.Tool
  def description, do: "Lists files in the vault matching a glob pattern"

  @impl ReAct.Tool
  def parameters do
    [
      %{
        name: "pattern",
        type: "string",
        description: "Glob pattern (e.g., '**/*.md' or 'notes/*.txt')",
        required: true
      }
    ]
  end

  @impl ReAct.Tool
  def run(%{"pattern" => pattern}, _context) do
    files = SafeToolsSkill.list_files(pattern)
    {:ok, %{files: files}}
  end
end
