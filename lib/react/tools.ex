defmodule ReAct.Tools do
  @moduledoc "Registry of all built-in ReAct tools."

  @tools [
    ReAct.Tools.ReadFile,
    ReAct.Tools.WriteFile,
    ReAct.Tools.ListFiles,
    ReAct.Tools.FetchUrl,
    ReAct.Tools.Shell
  ]

  @doc "Returns all built-in tool modules."
  @spec all() :: [module()]
  def all, do: @tools
end
