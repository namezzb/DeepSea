// 深境 DeepSea - 主页面
// TODO: 集成 ArkGraphics 3D Component3D 组件

@Entry
@Component
struct Index {
  @State currentDepth: number = 0
  @State discoveredSpecies: number = 0

  build() {
    Column() {
      Text('深度: ' + this.currentDepth + 'm')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
      
      // TODO: Component3D 3D场景
      // TODO: 粒子系统（焦散/气泡/海雪）
      // TODO: 深度雾 Shader
      // TODO: 生物发光系统
      
      Text('已发现: ' + this.discoveredSpecies + ' 种生物')
        .fontSize(16)
        .fontColor('#88CCFF')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#001133')
  }
}
