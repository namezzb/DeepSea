import { FISH_SPECS, FishSpec, positionAt } from '../model/OceanSceneModel';

@Component
struct SwimmingFish {
  spec: FishSpec = FISH_SPECS[0];
  @State horizontalPosition: number = 0;
  @State verticalDrift: number = 0;

  aboutToAppear(): void {
    this.horizontalPosition = positionAt(this.spec, this.spec.initialProgress);
    setTimeout(() => {
      this.getUIContext().animateTo({
        duration: this.spec.duration,
        delay: this.spec.delay,
        curve: Curve.Linear,
        iterations: -1,
        playMode: PlayMode.Normal
      }, () => {
        this.horizontalPosition = this.spec.endX;
      });
      this.getUIContext().animateTo({
        duration: 2400 + this.spec.delay,
        curve: Curve.EaseInOut,
        iterations: -1,
        playMode: PlayMode.Alternate
      }, () => {
        this.verticalDrift = 12;
      });
    }, 60);
  }

  build() {
    Text(this.spec.symbol)
      .id(`fish-${this.spec.id}`)
      .fontSize(38)
      // 模拟器对彩色 emoji Text 做负向 X 缩放会产生大片黑色合成纹理；方向由路线表达。
      .scale({ x: this.spec.scale, y: this.spec.scale })
      .position({ x: this.horizontalPosition, y: this.spec.depth + this.verticalDrift })
      .accessibilityDescription(`${this.spec.name}正在珊瑚花园游动`)
  }
}

@Component
struct RisingBubble {
  startX: number = 40;
  startY: number = 650;
  diameter: number = 7;
  delay: number = 0;
  @State bubbleY: number = 650;
  @State bubbleOpacity: number = 0.18;

  aboutToAppear(): void {
    this.bubbleY = this.startY;
    setTimeout(() => {
      this.getUIContext().animateTo({
        duration: 7800 + this.delay,
        delay: this.delay,
        curve: Curve.Linear,
        iterations: -1,
        playMode: PlayMode.Normal
      }, () => {
        this.bubbleY = 80;
        this.bubbleOpacity = 0.72;
      });
    }, 80);
  }

  build() {
    Circle()
      .width(this.diameter)
      .height(this.diameter)
      .fill('#6EE7F2')
      .stroke('#D6FBFF')
      .strokeWidth(1)
      .opacity(this.bubbleOpacity)
      .position({ x: this.startX, y: this.bubbleY })
  }
}

@Entry
@Component
struct Index {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 180,
          colors: [['#178DA2', 0.0], ['#0A607D', 0.38], ['#073A61', 0.72], ['#061E3D', 1.0]]
        })

      // 从海面落下的柔和光柱。
      Row()
        .width(155)
        .height(480)
        .backgroundColor('#B9F8EF')
        .opacity(0.075)
        .rotate({ angle: 8 })
        .position({ x: 34, y: -90 })

      RisingBubble({ startX: 55, startY: 690, diameter: 6, delay: 900 })
      RisingBubble({ startX: 105, startY: 610, diameter: 9, delay: 2500 })
      RisingBubble({ startX: 284, startY: 720, diameter: 5, delay: 400 })
      RisingBubble({ startX: 338, startY: 590, diameter: 8, delay: 3200 })

      ForEach(FISH_SPECS, (fish: FishSpec) => {
        SwimmingFish({ spec: fish })
      }, (fish: FishSpec) => fish.id)

      // 海床与分层珊瑚剪影。
      Row()
        .width('100%')
        .height(135)
        .backgroundColor('#082D49')
        .borderRadius({ topLeft: 90, topRight: 120 })
        .position({ x: 0, y: 675 })

      Row({ space: 8 }) {
        Text('♒').fontSize(82).fontColor('#F06E78')
        Text('♨').fontSize(96).fontColor('#F7A35C')
        Text('♒').fontSize(70).fontColor('#9D6BD8')
      }
      .id('coral-garden')
      .position({ x: 18, y: 610 })
      .accessibilityDescription('绚烂的珊瑚花园')

      Row({ space: 4 }) {
        Text('✦').fontSize(42).fontColor('#D569B5')
        Text('♒').fontSize(72).fontColor('#53C9A6')
        Text('✦').fontSize(34).fontColor('#F0C35A')
      }
      .position({ x: 242, y: 640 })

      Column({ space: 5 }) {
        Text('珊瑚花园')
          .fontSize(19)
          .fontWeight(FontWeight.Medium)
          .fontColor('#F0FFFF')
          .letterSpacing(2)
        Text('18 m · 阳光仍在水中呼吸')
          .id('scene-status')
          .fontSize(12)
          .fontColor('#D0F5F4')
          .opacity(0.86)
      }
      .id('ocean-demo-root')
      .position({ x: 24, y: 54 })
      .accessibilityDescription('动态珊瑚花园演示场景')

      Text('静静观看，生命会自己经过')
        .fontSize(12)
        .fontColor('#C9ECEE')
        .opacity(0.68)
        .position({ x: 24, y: 750 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#061E3D')
  }
}
