# Telescope 行标签跳转

在 Telescope 输入框中按原有的 `<C-s>`，再输入行标签，即可选中对应条目。
选中后仍停留在输入框，不会自动打开条目；按回车确认，按 Esc 取消标签跳转。

- 只标记当前结果窗口中可见、实际可选且内容非空的条目。
- 输入框在顶部时，标签从上往下分配；输入框在底部时，从下往上分配。
- 标签沿用 `lua/user/telescope_pick.lua` 中的 `labels` 顺序，先小写再使用对应大写。
  当前顺序以 `s、d、f、j…` 开始；可见条目超过单键标签数量时使用两键标签。
- 过滤后按当前结果重新分配标签；异步更新替换了原条目时，不会误选新条目。

实现位于 `lua/user/telescope_pick.lua`，沿用 Flash 渲染和按键处理，
由个人 Telescope 配置接入。普通编辑窗口中的 Flash 跳转配置保持独立。

回归检查：

```sh
nvim --headless -u NONE -l tests/telescope_pick_spec.lua
```
