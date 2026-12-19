# projects/

每个子目录是一个项目工作区，所有角色 bot 共用。`_` 开头的目录是模板/内部目录，夜班不处理。

一个项目目录长这样：

- `CLAUDE.md`：项目说明、团队角色、记忆与任务规则（bot 进入项目先读它）
- `memory/`：项目共享记忆（事实、决策、术语）
- `tasks/inbox.md`：白天收任务；夜班只做未勾选的 `- [ ]`
- `bots.json`：已创建的项目 bot 名字映射（初始只有 `产品`；`研发`/`评审`/`测试` 等由产品按需创建后写入）
- `reports/`：夜班日报，文件名 `YYYY-MM-DD.md`
- `docs/`：产品文档、测试文档等产出
- 代码：直接放项目目录（或独立 git 仓库）

新建项目：

```bash
bash __PROJECTS_DIR__/new-project.sh <项目名> "一句话目标"
```

脚本会复制模板、替换标题、写入目标、初始化 `STATUS.md`，并在 `PORTFOLIO.md` 加一行。

夜间流程见 `NIGHTLY.md`。