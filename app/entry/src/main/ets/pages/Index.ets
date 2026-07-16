@Entry
@Component
struct Index {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 这是工程基线的静态入海序章：后续由真实三维海洋场景替换。
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#071F37')

      Column()
        .width('100%')
        .height('46%')
        .backgroundColor('#49B8C7')

      Column()
        .width('100%')
        .height('28%')
        .backgroundColor('#1D7F99')
        .opacity(0.72)
        .align(Alignment.Top)

      Column({ space: 8 }) {
        Text('深境')
          .id('app-title')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor('#E5FBFF')
          .letterSpacing(3)
        Text('海面之下，世界正在苏醒')
          .id('app-subtitle')
          .fontSize(13)
          .fontColor('#D5F4F6')
          .opacity(0.86)
      }
      .align(Alignment.TopStart)
      .margin({ top: 58, left: 26 })

      Column({ space: 12 }) {
        Text('沿光线，向更深处')
          .fontSize(28)
          .fontWeight(FontWeight.Medium)
          .fontColor('#F4FFFF')
        Text('一次安静的入海，正在开始')
          .fontSize(15)
          .fontColor('#D7F5F7')
          .opacity(0.88)
      }
      .align(Alignment.Center)

      Column({ space: 7 }) {
        Text('0 m')
          .fontSize(11)
          .fontColor('#E0F9FC')
        Column()
          .width(1)
          .height(132)
          .backgroundColor('#D7F8FA')
          .opacity(0.62)
        Text('10 m')
          .fontSize(11)
          .fontColor('#D0EEF2')
          .opacity(0.8)
      }
      .align(Alignment.TopEnd)
      .margin({ top: 138, right: 20 })

      Column({ space: 8 }) {
        Text('浅海 · 光仍能抵达')
          .fontSize(14)
          .fontColor('#E4FAFC')
        Text('沿着向下延伸的光，开始第一次下潜')
          .fontSize(13)
          .fontColor('#C2E5EA')
          .opacity(0.82)
      }
      .align(Alignment.BottomStart)
      .margin({ left: 26, right: 42, bottom: 54 })
    }
    .id('deepsea-app-root')
    .height('100%')
    .width('100%')
  }
}
