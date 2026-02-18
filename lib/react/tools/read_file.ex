defmodule ReAct.Tools.ReadFile do
  @moduledoc "Tool for reading files from the vault directory."

  @behaviour ReAct.Tool

  alias IExReAct.SafeToolsSkill

  @impl ReAct.Tool
  def name, do: "read_file"

  @impl ReAct.Tool
  def description, do: "Reads a file from the vault directory"

  @impl ReAct.Tool
  def parameters do
    [
      %{
        name: "path",
        type: "string",
        description: "Path relative to vault (e.g., 'notes/idea.md')",
        required: true
      }
    ]
  end

  @impl ReAct.Tool
  def run(%{"path" => path}, _context) do
    case SafeToolsSkill.read_file(path) do
      {:ok, content} -> {:ok, %{content: content}}
      {:error, reason} -> {:error, inspect(reason)}
    end
  rescue
    e in ArgumentError -> {:error, e.message}
  end
end
