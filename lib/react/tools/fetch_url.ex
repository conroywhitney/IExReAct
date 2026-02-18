defmodule ReAct.Tools.FetchUrl do
  @moduledoc "Tool for fetching content from allowlisted URLs."

  @behaviour ReAct.Tool

  alias IExReAct.SafeToolsSkill

  @impl ReAct.Tool
  def name, do: "fetch_url"

  @impl ReAct.Tool
  def description, do: "Fetches content from an allowlisted URL (github.com, hexdocs.pm, etc.)"

  @impl ReAct.Tool
  def parameters do
    [
      %{
        name: "url",
        type: "string",
        description: "URL to fetch (must be from allowlisted domain)",
        required: true
      }
    ]
  end

  @impl ReAct.Tool
  def run(%{"url" => url}, _context) do
    case SafeToolsSkill.fetch_url(url) do
      {:ok, body} -> {:ok, %{content: body}}
      {:error, reason} -> {:error, reason}
    end
  end
end
