defmodule ReAct.Tools.Shell do
  @moduledoc "Tool for executing sandboxed shell commands via TrumanShell."

  @behaviour ReAct.Tool

  @impl ReAct.Tool
  def name, do: "shell"

  @impl ReAct.Tool
  def description, do: "Executes a shell command (ls, cat, grep, etc.) in a sandboxed environment"

  @impl ReAct.Tool
  def parameters do
    [
      %{
        name: "command",
        type: "string",
        description: "Shell command to execute (e.g., 'ls -la', 'cat file.txt')",
        required: true
      }
    ]
  end

  @impl ReAct.Tool
  def run(%{"command" => command}, _context) do
    case TrumanShell.execute(command) do
      {:ok, output} -> {:ok, %{output: output}}
      {:error, reason} -> {:error, reason}
    end
  end
end
