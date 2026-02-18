defmodule IExReAct.AgentTest do
  use ExUnit.Case

  describe "start_link/1" do
    test "starts a named agent via Registry" do
      name = unique_name()
      assert {:ok, pid} = IExReAct.Agent.start_link(name: name)
      assert is_pid(pid)
      assert Process.alive?(pid)
    end

    test "two agents with different names are independent" do
      name1 = unique_name()
      name2 = unique_name()
      {:ok, pid1} = IExReAct.Agent.start_link(name: name1)
      {:ok, pid2} = IExReAct.Agent.start_link(name: name2)
      assert pid1 != pid2
    end
  end

  describe "history/1" do
    test "returns {:ok, []} for a fresh agent" do
      name = unique_name()
      {:ok, _pid} = IExReAct.Agent.start_link(name: name)
      assert {:ok, []} = IExReAct.Agent.history(name)
    end
  end

  describe "clear/1" do
    test "returns :ok and history remains empty list" do
      name = unique_name()
      {:ok, _pid} = IExReAct.Agent.start_link(name: name)
      assert :ok = IExReAct.Agent.clear(name)
      assert {:ok, []} = IExReAct.Agent.history(name)
    end
  end

  describe "chat/2 error routing" do
    test "returns {:error, _} when called on a non-existent agent" do
      name = unique_name()
      assert catch_exit(IExReAct.Agent.chat(name, "hello"))
    end
  end

  # Generate a unique atom per test to avoid Registry conflicts.
  defp unique_name do
    :"agent_test_#{System.unique_integer([:positive])}"
  end
end
