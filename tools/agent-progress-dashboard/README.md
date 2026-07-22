# DeepSea Agent 开发面板

这是一个独立的、本地只读 H5 面板。它不属于 HarmonyOS 应用，也不会构建、部署或修改产品代码。

~~~sh
./run.sh dashboard
~~~

默认地址是 http://127.0.0.1:4318 。若端口已被占用，可指定另一个端口：

~~~sh
./run.sh dashboard --port 4321
~~~

面板只绑定回环地址，并通过文件监听加短轮询读取下列文件：

- features.json：状态统计、当前焦点、依赖就绪队列、筛选和功能详情。
- progress.md：当前交接、阻塞项和最近节点。
- memory.md：当前有效经验与完整原文。

保存任一文件后，浏览器通过同源 SSE 自动刷新；当 JSON 暂时无效时，页面会显示错误提示，并在下一次有效保存后恢复。面板还显示当前 Git 分支、工作区修改数量，以及这三份状态文件的最近提交。

验证本工具：

~~~sh
node tools/agent-progress-dashboard/test-dashboard.mjs
~~~
