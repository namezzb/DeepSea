# F-002 G0 载荷资产登记

| 随包路径 | 用途 | 来源与固定版本 | 许可 | 获取时间 | 审核状态 |
| --- | --- | --- | --- | --- | --- |
| `assets/barramundi-fish.glb` | 验证离线 GLB、WebP 纹理与实例化鱼群 | Khronos glTF Sample Assets `BarramundiFish`；本地派生自既有原型资产 | CC0 1.0 | 2026-07-20 | 已审核-可用 |
| `assets/gate-texture.ktx2` | 验证 ETC1S KTX2/Basis 转码 | three.js `r185`，`examples/textures/ktx2/2d_etc1s.ktx2` | MIT | 2026-07-20 | 已审核-可用 |
| `assets/basis_transcoder.js`、`assets/basis_transcoder.wasm` | KTX2 运行时转码 | three.js npm `0.185.0`，由 Vite 从依赖中复制 | MIT | 2026-07-20 | 已审核-可用 |
| Web 载荷中的 three.js 代码 | WebGL2、GLB 与 KTX2 加载 | three.js npm `0.185.0`，tag `r185` / `cb3b077ee63818a8cc1ab273f08704d89b8ac492` | MIT | 2026-07-20 | 已审核-可用 |

GLB 已由既有原型使用 glTF-Transform 做离线体积优化；不改变其 CC0 许可。最终发布资产仍由 `F-006` 的统一登记门禁负责。
