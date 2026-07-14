# QuickStartLLM

QuickStartLLM 为 Windows 资源管理器添加一个“在此处启动LLM命令行”右键菜单，可以在当前目录中选择预设模型并启动 Claude Code。

支持两种终端：

- `-cli`：使用 Windows Terminal 启动。
- `tabby`：在 Tabby 中打开当前目录，然后自动粘贴并执行 Claude Code 命令。

## 菜单选项

| 菜单名称 | 终端 | 执行命令 |
| --- | --- | --- |
| `deepseek -cli` | Windows Terminal | `claude --dangerously-skip-permissions --model "deepseek-v4-pro[1M]"` |
| `deepseek tabby` | Tabby | `claude --dangerously-skip-permissions --model "deepseek-v4-pro[1M]"` |
| `glm -cli` | Windows Terminal | `claude --dangerously-skip-permissions --model "glm-5.2[1M]" --effort max` |
| `glm tabby` | Tabby | `claude --dangerously-skip-permissions --model "glm-5.2[1M]" --effort max` |
| `opus -cli` | Windows Terminal | `claude --dangerously-skip-permissions --model "claude-opus-4-8[1M]"` |
| `opus tabby` | Tabby | `claude --dangerously-skip-permissions --model "claude-opus-4-8[1M]"` |

菜单同时支持：

- 在文件夹空白处右键，使用当前目录。
- 直接右键文件夹，使用所选文件夹。

## 环境要求

- Windows 10 或 Windows 11。
- 已安装 Claude Code，并且可以在 PowerShell 中执行 `claude`。
- 使用 `-cli` 选项时，需要安装 Windows Terminal，并确保 `wt.exe` 可用。
- 使用 `tabby` 选项时，需要安装 Tabby。

脚本会依次在以下位置查找 Tabby：

1. 系统 `PATH` 中的 `tabby.exe`。
2. `%LOCALAPPDATA%\Programs\Tabby\Tabby.exe`。
3. `%LOCALAPPDATA%\Programs\tabby\Tabby.exe`。
4. `%ProgramFiles%\Tabby\Tabby.exe`。
5. `%ProgramFiles(x86)%\Tabby\Tabby.exe`。

## 安装

1. 下载或克隆本项目，并将文件放在一个不会随意移动的目录中。
2. 打开 `install-llm-context-menu.reg`，确认其中 `launch-llm-context-menu.ps1` 的绝对路径与实际位置一致。
3. 如果项目不在默认路径，请替换注册表文件里的脚本路径。`.reg` 文件中的路径分隔符需要写成双反斜杠，例如：

   ```reg
   C:\\Tools\\QuickStartLLM\\launch-llm-context-menu.ps1
   ```

4. 双击 `install-llm-context-menu.reg`，确认导入注册表。
5. 在资源管理器的目录空白处或文件夹上右键，打开“在此处启动LLM命令行”菜单。

Windows 11 用户可能需要先点击“显示更多选项”才能看到经典右键菜单。

注册表配置只写入当前用户的 `HKEY_CURRENT_USER`，安装时不需要管理员权限。

## 卸载

双击 `uninstall-llm-context-menu.reg` 并确认导入，即可删除资源管理器右键菜单。卸载操作不会删除项目文件、Claude Code 或终端软件。

## Tabby 启动方式

Tabby 的命令行接口在应用已经运行时存在窗口聚焦和参数传递方面的限制，因此本项目采用以下流程：

1. 让 Tabby 在当前目录打开终端。
2. 等待终端窗口就绪。
3. 将对应的 Claude 命令写入 Windows 剪贴板。
4. 激活 Tabby 窗口，模拟 `Ctrl+V` 和回车。

这个过程会覆盖当时的剪贴板文本。启动脚本以隐藏窗口运行，并在发送命令后自动退出，不会留下可见的 PowerShell 窗口。

## 修改模型

模型命令集中定义在 `launch-llm-context-menu.ps1` 的 `$commands` 中。修改模型时，还需要同步调整脚本参数中的 `ValidateSet` 以及 `install-llm-context-menu.reg` 内的菜单项。

修改注册表文件后，需要重新双击导入才能生效；只修改模型命令映射时不需要重新导入注册表。

## 排查问题

- 右键菜单没有出现：检查注册表中的脚本路径，重新导入安装文件；必要时重启资源管理器或重新登录 Windows。
- 提示找不到 `claude`：先在普通 PowerShell 中确认 `claude --version` 可以运行。
- Tabby 已打开但没有执行命令：确认 Tabby 窗口能够正常获得焦点，并查看 `launch-llm-context-menu.log`。
- 模型与选择不一致：确认当前 Claude Code 服务或代理支持 README 中列出的模型 ID，并检查日志中的 `ModelKey` 和 `Command`。
- 提示找不到 Tabby：将 Tabby 加入 `PATH`，或安装到脚本支持的默认目录。

## 安全提示

所有预设命令都包含 `--dangerously-skip-permissions`。该参数会跳过 Claude Code 的权限确认，仅应在你信任的目录和代码中使用。不要在来源不明的项目目录中启动这些菜单项。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `install-llm-context-menu.reg` | 安装当前用户的资源管理器右键菜单。 |
| `uninstall-llm-context-menu.reg` | 删除右键菜单。 |
| `launch-llm-context-menu.ps1` | 选择模型、启动终端并处理 Tabby 自动输入。 |
| `launch-llm-context-menu.log` | 运行时诊断日志，不纳入 Git。 |
