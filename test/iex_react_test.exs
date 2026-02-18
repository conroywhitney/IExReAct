defmodule IExReActTest do
  use ExUnit.Case

  describe "start/0" do
    test "returns {:ok, pid} when default agent is already supervised" do
      assert {:ok, pid} = IExReAct.start()
      assert is_pid(pid)
    end
  end

  describe "history/0" do
    test "returns {:ok, list} for the default agent" do
      assert {:ok, history} = IExReAct.history()
      assert is_list(history)
    end
  end

  describe "clear/0" do
    test "clears conversation history and returns :ok" do
      assert :ok = IExReAct.clear()
      assert {:ok, []} = IExReAct.history()
    end
  end
end
