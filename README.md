# 校园自习空间预约平台 · study-reserve

> 网页设计大赛参赛作品 · 静态站（HTML + DIV/CSS）· 5 页 · 3 人协作
> 组长（仓库维护 / 全局样式 / 首页）：ls

## 这是什么

一个"看得懂、点得通、样式统一"的信息型静态站：学生查空自习室 → 看预约规则 → 填预约单。
**无后端**：预约表单提交后跳转到须知页并提示成功，用前端跳转模拟闭环。

## 在线预览 / 本地运行

无需安装任何依赖，三种打开方式任选：

```powershell
# 方式一：直接双击 index.htm（最简单）
explorer index.htm

# 方式二：起一个本地静态服务器（推荐，路径行为与线上一致）
# 任选其一，装了哪个用哪个
python -m http.server 8000     # 然后浏览器访问 http://localhost:8000
npx http-server . -p 8000      # 同上
```

> 打开后请从首页开始逐个点一遍导航：5 个页面都应能互相到达，无 404、无死链。

## 目录结构

```
study-reserve/
├─ index.htm            首页：网站介绍（比赛强制要求，注意是 .htm 不是 .html）
├─ ls_01.html           栏目页：自习室列表（table 呈现）
├─ ls_02.html           内容页：预约表单（form）
├─ ls_03.html           内容页：预约须知（ul / ol 规则）
├─ ls_04.html           栏目页：关于我们 / 联系方式
├─ css/style.css        全局唯一样式表（只由组长修改）
├─ images/
│  ├─ banner/           首页横幅、页头装饰
│  ├─ rooms/            自习室图片 room-01.jpg …
│  └─ icons/            logo.png、no-img.png 等小图
├─ docs/
│  ├─ architecture.md   项目结构与架构方案（开工唯一事实来源）
│  ├─ skeleton.html     页面骨架模板（复制到根目录再改，别从零写）
│  └─ check-links.ps1   死链自检脚本
└─ README.md            本文件
```

## 分工

| 角色 | 负责文件 | 关键要求 |
|---|---|---|
| 组长 ls | `index.htm`、`css/style.css`、`README.md`、PR 审核、全站联调 | **style.css 唯一写权限**；别人提样式需求由组长统一加 |
| 组员 A | `ls_01.html` | `table` + `img` + `a`，只用全局 class，不改 css |
| 组员 B | `ls_02.html`、`ls_03.html`、`ls_04.html` | `form` / `ul` / `ol` / `table`，只用全局 class，不改 css |

## 样式契约（写页面前必读）

所有页面只引用一个样式表：

```html
<link rel="stylesheet" href="css/style.css">
```

可用的 class 全部列在 `docs/architecture.md` §6「CSS 契约表」。**表里没有的样式不要自己写**，
发现缺样式就在群里提一句，由组长加到 `style.css`。

页面骨架统一为（不要自己另发明结构，直接复制 `docs/skeleton.html`，把 `<link>` 改成 `css/style.css`）：

```html
<div class="container">
  <div class="site-header"> … logo + ul.site-nav … </div>
  <div class="breadcrumb"> … 首页 &gt; 栏目 &gt; 当前 … </div>
  <div class="main">
    <div class="content"> … section / card-grid / table / form … </div>
    <div class="aside"> … 侧栏卡片 … </div>
  </div>
  <div class="site-footer"> … 4 列 + .copyright … </div>
</div>
```

## Git 协作规则

- 分支：`feat/list`（A）、`feat/form`（B）、`feat/home-css`（组长）；**不要直接 push main**。
- commit 前缀：`feat:` 新功能 / `style:` 样式 / `fix:` 修错 / `docs:` 文档。
- 每次收工前 push 自己的分支，避免丢代码。合并走 Pull Request，由组长 review：
  只看三件事 —— class 有没有越界、链接对不对、`img` 有没有 `alt`。

```powershell
git clone https://github.com/aismzl0/-.git
cd -
git switch -c feat/list
# …改 ls_01.html…
git add ls_01.html
git commit -m "feat: 自习室列表页表格与图文卡"
git push -u origin feat/list
```

## 提交前自检（组长执行）

```powershell
# 1) 死链检查：输出每个坏链接的 文件 → 行号 → 无效目标，退出码 0 才算过
powershell -ExecutionPolicy Bypass -File docs\check-links.ps1

# 2) 文件名核对：首页必须是 index.htm，其余必须是 ls_0N.html
Get-ChildItem *.htm*, *.html | Select-Object Name

# 3) 三个分辨率看一眼：1366×768 / 1920×1080 / 手机 375
```

## 素材来源与版权

图片素材：自拍 / 来自 [Pexels](https://www.pexels.com)（CC0）与 [Unsplash](https://unsplash.com)（Unsplash License）。
不使用任何来源不明的图片；如替换素材请在此处补充来源与授权说明。
