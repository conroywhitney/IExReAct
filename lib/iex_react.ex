defmodule IExReAct do
  @moduledoc """
  A minimal ReAct agent for IEx demonstrating safe tool use.

  Delegates to `IExReAct.Agent` using the `:default` supervised agent.
  For multiple simultaneous agents, use `IExReAct.Agent` directly.
  """

  @doc """
  Starts the default agent (no-op if already running under supervision).

  Returns `{:ok, pid}` on success.
  """
  def start(opts \\ []) do
    case IExReAct.Agent.start_link([{:name, :default} | opts]) do
      {:ok, pid} -> {:ok, pid}
      {:error, {:already_started, pid}} -> {:ok, pid}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc "Sends a message to the default agent."
  def chat(message, opts \\ []) do
    IExReAct.Agent.chat(:default, message, opts)
  rescue
    e in ArgumentError -> {:error, {:not_started, e.message}}
  catch
    :exit, {:noproc, _} -> {:error, :not_started}
  end

  @doc "Returns the conversation history for the default agent."
  def history do
    IExReAct.Agent.history(:default)
  rescue
    e in ArgumentError -> {:error, {:not_started, e.message}}
  catch
    :exit, {:noproc, _} -> {:error, :not_started}
  end

  @doc "Clears the conversation history for the default agent."
  def clear do
    IExReAct.Agent.clear(:default)
  rescue
    e in ArgumentError -> {:error, {:not_started, e.message}}
  catch
    :exit, {:noproc, _} -> {:error, :not_started}
  end
end
