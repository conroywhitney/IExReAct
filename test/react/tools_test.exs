defmodule ReAct.ToolsTest do
  use ExUnit.Case, async: true

  describe "ReAct.Tools.all/0" do
    test "returns a non-empty list of modules" do
      tools = ReAct.Tools.all()
      assert is_list(tools)
      assert length(tools) == 5
    end

    test "all returned modules implement ReAct.Tool" do
      for tool <- ReAct.Tools.all() do
        assert ReAct.Tool.implements?(tool),
               "Expected #{inspect(tool)} to implement ReAct.Tool"
      end
    end

    test "includes the five expected tools" do
      tools = ReAct.Tools.all()
      assert ReAct.Tools.ReadFile in tools
      assert ReAct.Tools.WriteFile in tools
      assert ReAct.Tools.ListFiles in tools
      assert ReAct.Tools.FetchUrl in tools
      assert ReAct.Tools.Shell in tools
    end

    test "all tool names are unique strings" do
      names = Enum.map(ReAct.Tools.all(), & &1.name())
      assert length(names) == length(Enum.uniq(names))
      assert Enum.all?(names, &is_binary/1)
    end
  end

  describe "individual tool schemas" do
    for tool <- [
          ReAct.Tools.ReadFile,
          ReAct.Tools.WriteFile,
          ReAct.Tools.ListFiles,
          ReAct.Tools.FetchUrl,
          ReAct.Tools.Shell
        ] do
      test "#{tool} produces a valid Anthropic schema" do
        schema = ReAct.Tool.to_anthropic_schema(unquote(tool))
        assert is_binary(schema.name)
        assert is_binary(schema.description)
        assert schema.input_schema.type == "object"
        assert is_map(schema.input_schema.properties)
        assert is_list(schema.input_schema.required)
      end

      test "#{tool} produces a valid OpenAI schema" do
        schema = ReAct.Tool.to_openai_schema(unquote(tool))
        assert schema.type == "function"
        assert is_binary(schema.function.name)
        assert is_binary(schema.function.description)
        assert schema.function.parameters.type == "object"
      end
    end
  end

  describe "ReAct.Tools.ReadFile" do
    test "name is read_file" do
      assert ReAct.Tools.ReadFile.name() == "read_file"
    end

    test "has one required parameter: path" do
      params = ReAct.Tools.ReadFile.parameters()
      assert length(params) == 1
      [p] = params
      assert p.name == "path"
      assert p.required == true
    end

    test "returns error for path traversal" do
      assert {:error, _reason} = ReAct.Tools.ReadFile.run(%{"path" => "../etc/passwd"}, %{})
    end

    test "returns error for missing file" do
      assert {:error, _reason} = ReAct.Tools.ReadFile.run(%{"path" => "nonexistent.txt"}, %{})
    end

    test "reads an existing vault file" do
      File.mkdir_p!("vault/react_test")
      File.write!("vault/react_test/hello.txt", "world")
      on_exit(fn -> File.rm_rf!("vault/react_test") end)

      assert {:ok, %{content: "world"}} =
               ReAct.Tools.ReadFile.run(%{"path" => "react_test/hello.txt"}, %{})
    end
  end

  describe "ReAct.Tools.WriteFile" do
    test "name is write_file" do
      assert ReAct.Tools.WriteFile.name() == "write_file"
    end

    test "has two required parameters: path and content" do
      params = ReAct.Tools.WriteFile.parameters()
      assert length(params) == 2
      names = Enum.map(params, & &1.name)
      assert "path" in names
      assert "content" in names
      assert Enum.all?(params, & &1.required)
    end

    test "writes a file and returns ok" do
      on_exit(fn -> File.rm_rf!("vault/react_write_test") end)

      assert {:ok, %{status: status}} =
               ReAct.Tools.WriteFile.run(
                 %{"path" => "react_write_test/out.txt", "content" => "data"},
                 %{}
               )

      assert String.contains?(status, "react_write_test/out.txt")
      assert File.read!("vault/react_write_test/out.txt") == "data"
    end

    test "returns error for path traversal" do
      assert {:error, _} =
               ReAct.Tools.WriteFile.run(%{"path" => "../evil.txt", "content" => "x"}, %{})
    end
  end

  describe "ReAct.Tools.ListFiles" do
    test "name is list_files" do
      assert ReAct.Tools.ListFiles.name() == "list_files"
    end

    test "lists matching files" do
      File.mkdir_p!("vault/react_list_test")
      File.write!("vault/react_list_test/a.md", "a")
      File.write!("vault/react_list_test/b.md", "b")
      File.write!("vault/react_list_test/c.txt", "c")
      on_exit(fn -> File.rm_rf!("vault/react_list_test") end)

      assert {:ok, %{files: files}} =
               ReAct.Tools.ListFiles.run(%{"pattern" => "react_list_test/*.md"}, %{})

      assert Enum.sort(files) == ["react_list_test/a.md", "react_list_test/b.md"]
    end

    test "returns empty list when no files match" do
      assert {:ok, %{files: []}} =
               ReAct.Tools.ListFiles.run(%{"pattern" => "nonexistent_dir/*.md"}, %{})
    end
  end

  describe "ReAct.Tools.FetchUrl" do
    test "name is fetch_url" do
      assert ReAct.Tools.FetchUrl.name() == "fetch_url"
    end

    test "blocks non-allowlisted domains" do
      assert {:error, "Domain not allowed: evil.com"} =
               ReAct.Tools.FetchUrl.run(%{"url" => "https://evil.com/data"}, %{})
    end
  end

  describe "ReAct.Tools.Shell" do
    test "name is shell" do
      assert ReAct.Tools.Shell.name() == "shell"
    end

    test "has one required parameter: command" do
      params = ReAct.Tools.Shell.parameters()
      assert length(params) == 1
      [p] = params
      assert p.name == "command"
      assert p.required == true
    end
  end
end
