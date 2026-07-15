# 深度切片 UI 原型

**PROTOTYPE — 可随时删除，不是生产代码。**

问题：不离开海洋观赏体验的前提下，用户如何理解深度、光照、压力、典型生命与科学资料？

启动：

```sh
python3 -m http.server 4173 --directory prototypes/depth-slice-prototype
```

打开 `http://localhost:4173/?variant=A`。

- `?variant=A`：海水立柱，最接近“把海水切开”的沉浸式隐喻。
- `?variant=B`：科学横切，空间较少、信息最清晰。
- `?variant=C`：档案透镜，把切片做成独立的观看仪式。

底部箭头或键盘左右键切换方案。拖动任一深度滑杆，观察 0–11,000m 的状态改变；点击“切开看看/展开科学依据/听见这一层”与“收回海水/回到海中”。
