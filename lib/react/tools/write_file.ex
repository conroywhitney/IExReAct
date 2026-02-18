defmodule ReAct.Tools.WriteFile do
  @moduledoc "Tool for writing files to the vault directory."

  @behaviour ReAct.Tool

  alias IExReAct.SafeToolsSkill

  @impl ReAct.Tool
  def name, do: "write_file"

  @impl ReAct.Tool
  def description, do: "Writes content to a file in the vault directory"

  @impl ReAct.Tool
  def parameters do
    [
      %{
        name: "path",
        type: "string",
        description: "Path relative to vault",
        required: true
      },
      %{
        name: "content",
        type: "string",
        description: "Content to write",
        required: true
      }
    ]
  end

  @impl ReAct.Tool
  def run(%{"path" => path, "content" => content}, _context) do
    SafeToolsSkill.write_file(path, content)
    {:ok, %{status: "File written successfully to #{path}"}}
  rescue
    e in ArgumentError -> {:error, e.message}
  end
end
