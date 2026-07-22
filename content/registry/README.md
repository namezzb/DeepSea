# 内容登记与发布资格门禁

`shallows-content-registry.json` 是当前浅海随包内容的唯一发布资格登记：每个重点分类记录保存稳定 ID、学名、权威分类标识、中文名来源、事实来源、版本、获取日期和审核状态；每个随包模型、纹理、图片、声音或动画记录作者、原始来源、许可证、三种权利、派生说明和审核状态。

`node scripts/verify-content-registry.mjs --target internal` 只允许已完整登记的内部原型内容进入日常构建。`--target release --profile <id>` 额外要求商业使用、修改、再分发均明确允许，且资产、关联物种和事实均已获发布审核。当前 `current-release-readiness-audit` 故意失败：它应指出加勒比礁鲨的 CC BY-NC 与不可再分发边界，以及仍待审核的资产；`open-assets-reference` 则是通过的开放资产基准。

这个登记只用于开发期人工审核和随包构建门禁；产品运行时不得抓取 WoRMS、论文页、模型站或其他第三方来源。
