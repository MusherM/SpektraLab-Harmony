import { common } from '@kit.AbilityKit';
import { accessibility } from '@kit.AccessibilityKit';
import { preferences } from '@kit.ArkData';
import { curves, window } from '@kit.ArkUI';
import { settings } from '@kit.BasicServicesKit';
import { vibrator } from '@kit.SensorServiceKit';
import { util } from '@kit.ArkTS';
import { materialOrder } from '../common/MaterialOrder';
import {
  buildCreditsFilmFrames,
  buildCreditsTimeline,
  CreditsFilmFrame,
  CreditsTimeline,
  FILM_STRIP_TILT_DEG
} from '../common/CreditsRules';

interface StockSummary {
  id: string;
  name: string;
  paper: boolean;
  group: string;
}

interface DustSpec {
  id: string;
  xPercent: string;
  yPercent: string;
  size: number;
  baseOpacity: number;
  driftY: number;
}

const DEFAULT_FILM_HEAD: string[] = ['kodak_gold_200', 'kodak_portra_400', 'cinestill_800t'];
const FRAME_WIDTH_VP: number = 148;
const FRAME_GAP_VP: number = 10;
const FRAME_STEP_VP: number = FRAME_WIDTH_VP + FRAME_GAP_VP;
const SPROCKET_SLOTS: number[] = [0, 1, 2, 3, 4, 5, 6];

const GOLD_DUST_SPECS: DustSpec[] = [
  { id: 'd1', xPercent: '14%', yPercent: '24%', size: 3.5, baseOpacity: 0.48, driftY: -28 },
  { id: 'd2', xPercent: '82%', yPercent: '20%', size: 2.5, baseOpacity: 0.42, driftY: -22 },
  { id: 'd3', xPercent: '22%', yPercent: '68%', size: 3.0, baseOpacity: 0.38, driftY: -34 },
  { id: 'd4', xPercent: '76%', yPercent: '62%', size: 4.0, baseOpacity: 0.45, driftY: -30 },
  { id: 'd5', xPercent: '32%', yPercent: '34%', size: 2.0, baseOpacity: 0.36, driftY: -20 },
  { id: 'd6', xPercent: '68%', yPercent: '36%', size: 2.8, baseOpacity: 0.40, driftY: -26 },
  { id: 'd7', xPercent: '18%', yPercent: '48%', size: 2.2, baseOpacity: 0.34, driftY: -24 },
  { id: 'd8', xPercent: '86%', yPercent: '46%', size: 3.2, baseOpacity: 0.44, driftY: -28 }
];

@Entry
@Component
struct Credits {
  @StorageProp('darkroomWindowWidth') private windowWidthPx: number = 1260;
  @State private frames: CreditsFilmFrame[] = buildCreditsFilmFrames([]);
  @State private safelightOpacity: number = 0;
  @State private safelightScale: number = 0.88;
  @State private warmGlowOpacity: number = 0;
  @State private stripOpacity: number = 0;
  @State private stripOffsetX: number = 960;
  @State private apertureAngle: number = 0;
  @State private apertureScale: number = 0.86;
  @State private apertureOpacity: number = 0.72;
  @State private flashOpacity: number = 0;
  @State private musherReveal: number = 0;
  @State private musherBlur: number = 14;
  @State private donutReveal: number = 0;
  @State private donutBlur: number = 14;
  @State private heartReveal: number = 0;
  @State private heartBlur: number = 10;
  @State private heartbeat: number = 0.88;
  @State private dustOpacity: number = 0;
  @State private dustPhase: number = 0;
  @State private sceneOpacity: number = 1;

  private timers: number[] = [];
  private active: boolean = false;
  private closing: boolean = false;
  private softHapticSupported: boolean = false;
  private hardHapticSupported: boolean = false;
  private mainWindow: window.Window | undefined = undefined;

  aboutToAppear(): void {
    this.active = true;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    window.getLastWindow(context).then((win: window.Window) => {
      if (!this.active) return;
      this.mainWindow = win;
      win.setWindowSystemBarEnable([]).catch(() => {});
    }).catch(() => {});

    this.prepareHaptics();
    const reduced = this.detectReducedMotion(context);
    const timeline = buildCreditsTimeline(reduced);
    this.loadOrderedFilmFrames(context);
    this.runTimeline(timeline);
  }

  aboutToDisappear(): void {
    this.active = false;
    this.clearTimers();
    vibrator.stopVibration().catch(() => {});
    this.mainWindow?.setWindowSystemBarEnable(['status', 'navigation']).catch(() => {});
  }

  onBackPress(): boolean {
    this.close();
    return true;
  }

  private detectReducedMotion(context: common.UIAbilityContext): boolean {
    try {
      if (accessibility.isAnimationReduceEnabledSync()) return true;
    } catch (_) {}
    try {
      const scale = settings.getValueSync(context, settings.display.ANIMATOR_DURATION_SCALE, '1');
      if (scale === '0' || scale === '0.0') return true;
    } catch (_) {}
    return false;
  }

  private prepareHaptics(): void {
    vibrator.isSupportEffect(vibrator.HapticFeedback.EFFECT_SOFT).then((ok: boolean) => {
      this.softHapticSupported = ok;
    }).catch(() => {});
    vibrator.isSupportEffect(vibrator.HapticFeedback.EFFECT_HARD).then((ok: boolean) => {
      this.hardHapticSupported = ok;
    }).catch(() => {});
  }

  private pulseSoft(): void {
    if (!this.active || this.closing) return;
    if (this.softHapticSupported) {
      vibrator.startVibration(
        { type: 'preset', effectId: vibrator.HapticFeedback.EFFECT_SOFT, count: 1 },
        { usage: 'touch' }
      ).catch(() => {});
    } else {
      vibrator.startVibration({ type: 'time', duration: 10 }, { usage: 'touch' }).catch(() => {});
    }
  }

  private pulseHeavy(): void {
    if (!this.active || this.closing) return;
    if (this.hardHapticSupported) {
      vibrator.startVibration(
        { type: 'preset', effectId: vibrator.HapticFeedback.EFFECT_HARD, count: 1 },
        { usage: 'touch' }
      ).catch(() => {});
    } else {
      vibrator.startVibration({ type: 'time', duration: 32 }, { usage: 'touch' }).catch(() => {});
    }
  }

  private loadOrderedFilmFrames(context: common.UIAbilityContext): void {
    try {
      const bytes = context.resourceManager.getRawFileContentSync('stocks.json');
      const decoder = util.TextDecoder.create('utf-8');
      const stocks = JSON.parse(decoder.decodeWithStream(bytes)) as StockSummary[];
      const films = stocks
        .filter((s: StockSummary) => !s.paper)
        .sort((a: StockSummary, b: StockSummary) => a.group.localeCompare(b.group));
      const defaultIds = DEFAULT_FILM_HEAD.concat(films.map((s: StockSummary) => s.id));
      let savedIds: string[] = [];
      try {
        const prefs = preferences.getPreferencesSync(context, { name: 'settings' });
        savedIds = prefs.getSync('filmOrder', []) as string[];
      } catch (_) {}
      const orderedIds = materialOrder(defaultIds, savedIds);
      const nameById = new Map<string, string>();
      for (let i = 0; i < films.length; i++) {
        nameById.set(films[i].id, films[i].name);
      }
      const orderedNames: string[] = [];
      for (let i = 0; i < orderedIds.length; i++) {
        const name = nameById.get(orderedIds[i]);
        if (name) orderedNames.push(name);
      }
      if (orderedNames.length > 0) {
        this.frames = buildCreditsFilmFrames(orderedNames, 12);
      }
    } catch (_) {}
  }

  private stripTotalWidth(): number {
    return this.frames.length * FRAME_STEP_VP - FRAME_GAP_VP + 32;
  }

  private stripCenterOffsetForFrame(frameIndex: number): number {
    const totalWidth = this.stripTotalWidth();
    const frameCenter = 16 + frameIndex * FRAME_STEP_VP + FRAME_WIDTH_VP / 2;
    return totalWidth / 2 - frameCenter;
  }

  private runTimeline(timeline: CreditsTimeline): void {
    if (timeline.reducedMotion) {
      this.musherBlur = 0;
      this.donutBlur = 0;
      this.heartBlur = 0;
      this.heartbeat = 1;
      this.later(timeline.developMusherMs, () => {
        this.getUIContext().animateTo({ duration: 600, curve: Curve.EaseOut }, () => {
          this.warmGlowOpacity = 0.7;
          this.musherReveal = 1;
        });
      });
      this.later(timeline.developDonutMs, () => {
        this.getUIContext().animateTo({ duration: 600, curve: Curve.EaseOut }, () => {
          this.donutReveal = 1;
        });
      });
      this.later(timeline.developHeartMs, () => {
        this.getUIContext().animateTo({ duration: 500, curve: Curve.EaseOut }, () => {
          this.heartReveal = 1;
        });
      });
      this.later(timeline.autoExitMs, () => this.close());
      return;
    }

    const screenWidthVp = Math.max(360, this.getUIContext().px2vp(this.windowWidthPx));
    const totalStripWidth = this.frames.length * FRAME_STEP_VP - FRAME_GAP_VP;
    const focusIndex = Math.max(0, this.frames.length - 2);
    this.stripOffsetX = totalStripWidth / 2 + screenWidthVp * 0.7;
    const stopOffsetX = this.stripCenterOffsetForFrame(focusIndex);

    // Stage 1: 0–0.6s darkroom safelight dim + pulse
    this.later(timeline.safelightStartMs, () => {
      this.getUIContext().animateTo({ duration: 240, curve: Curve.EaseOut }, () => {
        this.safelightOpacity = 0.88;
        this.safelightScale = 1.04;
      });
    });
    this.later(timeline.safelightPulseMs, () => {
      this.getUIContext().animateTo({ duration: 300, curve: Curve.EaseInOut }, () => {
        this.safelightOpacity = 0.56;
        this.safelightScale = 0.96;
      });
    });

    // Stage 2: 0.6–3.0s 35mm film strip rapid transport with per-frame haptics
    this.later(timeline.stripStartMs, () => {
      this.stripOpacity = 1;
      this.getUIContext().animateTo(
        { duration: timeline.stripDurationMs, curve: curves.cubicBezierCurve(0.16, 0.84, 0.24, 1.0) },
        () => {
          this.stripOffsetX = stopOffsetX;
        }
      );
    });
    for (let i = 0; i < timeline.stripHapticDelaysMs.length; i++) {
      this.later(timeline.stripHapticDelaysMs[i], () => this.pulseSoft());
    }

    // Stage 3: 3.0–3.8s focus aperture expansion + enlarger warm-white flash + heavy haptic
    this.later(timeline.apertureOpenMs, () => {
      this.getUIContext().animateTo({ duration: 380, curve: Curve.EaseOut }, () => {
        this.apertureAngle = 150;
        this.apertureScale = 1.38;
        this.apertureOpacity = 1;
      });
    });
    this.later(timeline.flashStartMs, () => {
      this.pulseHeavy();
      this.getUIContext().animateTo({ duration: 150, curve: Curve.FastOutLinearIn }, () => {
        this.flashOpacity = 0.92;
      });
    });
    this.later(timeline.flashPeakMs, () => {
      this.stripOpacity = 0;
      this.safelightOpacity = 0;
      this.getUIContext().animateTo({ duration: 360, curve: Curve.EaseOut }, () => {
        this.flashOpacity = 0;
        this.warmGlowOpacity = 0.85;
      });
    });

    // Stage 4: 3.8–6.5s chemical developing from sepia/blur into sharp credits + floating gold dust
    this.later(timeline.developMusherMs, () => {
      this.getUIContext().animateTo({ duration: 1150, curve: Curve.EaseOut }, () => {
        this.musherReveal = 1;
        this.musherBlur = 0;
        this.dustOpacity = 1;
      });
      this.getUIContext().animateTo({ duration: 4800, curve: Curve.Linear }, () => {
        this.dustPhase = 1;
      });
    });
    this.later(timeline.developDonutMs, () => {
      this.getUIContext().animateTo({ duration: 1100, curve: Curve.EaseOut }, () => {
        this.donutReveal = 1;
        this.donutBlur = 0;
      });
    });
    this.later(timeline.developHeartMs, () => {
      this.getUIContext().animateTo({ duration: 800, curve: curves.springMotion(0.55, 0.78) }, () => {
        this.heartReveal = 1;
        this.heartBlur = 0;
        this.heartbeat = 1;
      });
    });
    this.later(timeline.heartbeatStartMs, () => {
      this.getUIContext().animateTo(
        { duration: 560, iterations: 2, playMode: PlayMode.Alternate, curve: Curve.EaseInOut },
        () => {
          this.heartbeat = 1.15;
        }
      );
    });

    // Auto exit at ~9s
    this.later(timeline.autoExitMs, () => this.close());
  }

  private later(delay: number, action: () => void): void {
    const id = setTimeout(() => {
      if (this.active && !this.closing) action();
    }, delay);
    this.timers.push(id);
  }

  private clearTimers(): void {
    for (let i = 0; i < this.timers.length; i++) {
      clearTimeout(this.timers[i]);
    }
    this.timers = [];
  }

  private close(): void {
    if (this.closing || !this.active) return;
    this.closing = true;
    this.clearTimers();
    vibrator.stopVibration().catch(() => {});
    this.getUIContext().animateTo(
      {
        duration: 380,
        curve: Curve.EaseIn,
        onFinish: () => {
          if (this.active) this.getUIContext().getRouter().back();
        }
      },
      () => {
        this.sceneOpacity = 0;
      }
    );
  }

  @Builder
  sprocketRow() {
    Row({ space: 10 }) {
      ForEach(SPROCKET_SLOTS, (slot: number) => {
        Column() {}
          .width(11)
          .height(8)
          .borderRadius(2)
          .backgroundColor('#09080A')
          .border({ width: 0.5, color: '#382B22', radius: 2 })
      }, (slot: number) => 'sp-' + slot)
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .padding({ left: 6, right: 6 })
  }

  @Builder
  filmFrameCell(frame: CreditsFilmFrame) {
    Column({ space: 5 }) {
      Row() {
        Text(frame.dxCode)
          .fontSize(9)
          .fontWeight(FontWeight.Medium)
          .fontColor('#C68B46')
          .letterSpacing(0.6)
        Text('▸ ' + frame.dxCode)
          .fontSize(8)
          .fontColor('#8A6337')
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 6, right: 6 })

      this.sprocketRow()

      Stack({ alignContent: Alignment.Center }) {
        Column({ space: 8 }) {
          if (frame.isFocusFrame) {
            Image($r('app.media.developing_aperture'))
              .width(34)
              .height(34)
              .rotate({ angle: this.apertureAngle })
              .scale({ x: this.apertureScale, y: this.apertureScale })
              .opacity(this.apertureOpacity)
          }
          Text(frame.filmName)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(frame.isFocusFrame ? '#F4E3C8' : '#C8B79E')
            .maxLines(2)
            .textAlign(TextAlign.Center)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .padding({ left: 10, right: 10 })
        .alignItems(HorizontalAlign.Center)
      }
      .width(FRAME_WIDTH_VP)
      .height(104)
      .borderRadius(4)
      .backgroundColor(frame.isFocusFrame ? '#261E18' : '#1E1814')
      .border({ width: 0.8, color: frame.isFocusFrame ? '#946B3B' : '#3C2F24', radius: 4 })

      this.sprocketRow()

      Row() {
        Text('35MM')
          .fontSize(8)
          .fontColor('#7D5A33')
          .letterSpacing(0.8)
        Text(frame.dxCode)
          .fontSize(9)
          .fontWeight(FontWeight.Medium)
          .fontColor('#C68B46')
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 6, right: 6 })
    }
    .width(FRAME_WIDTH_VP)
    .padding({ top: 7, bottom: 7 })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // Darkroom safelight crimson vignette (Stage 1)
      Stack() {
        Column() {}
          .width('100%')
          .height('100%')
          .radialGradient({
            center: ['50%', '50%'],
            radius: '78%',
            colors: [['#00000000', 0.25], ['#448C1414', 0.78], ['#886E0D0D', 1.0]]
          })
      }
      .width('100%')
      .height('100%')
      .scale({ x: this.safelightScale, y: this.safelightScale })
      .opacity(this.safelightOpacity)
      .accessibilityLevel('no')

      // Soft warm developing ambient glow (Stage 4)
      Circle()
        .width(340)
        .height(340)
        .fill(Color.Transparent)
        .radialGradient({
          center: ['50%', '50%'],
          radius: 170,
          colors: [['#24EFBD70', 0], ['#00EFBD70', 1]]
        })
        .opacity(this.warmGlowOpacity)
        .accessibilityLevel('no')

      // Floating gold dust specks (Stage 4)
      Stack() {
        ForEach(GOLD_DUST_SPECS, (spec: DustSpec) => {
          Circle()
            .width(spec.size)
            .height(spec.size)
            .fill('#F2C882')
            .position({ x: spec.xPercent, y: spec.yPercent })
            .translate({ y: spec.driftY * this.dustPhase })
            .opacity(this.dustOpacity * spec.baseOpacity)
        }, (spec: DustSpec) => spec.id)
      }
      .width('100%')
      .height('100%')
      .accessibilityLevel('no')

      // 35mm film strip transport (Stage 2 & 3)
      if (this.stripOpacity > 0) {
        Row({ space: FRAME_GAP_VP }) {
          ForEach(this.frames, (frame: CreditsFilmFrame) => {
            this.filmFrameCell(frame)
          }, (frame: CreditsFilmFrame) => 'frame-' + frame.index)
        }
        .width(this.stripTotalWidth())
        .padding({ left: 16, right: 16, top: 6, bottom: 6 })
        .backgroundColor('#16110E')
        .border({ width: 1, color: '#3E3024' })
        .shadow({ radius: 28, color: '#AA000000', offsetX: 0, offsetY: 10 })
        .translate({ x: this.stripOffsetX })
        .rotate({ angle: FILM_STRIP_TILT_DEG })
        .opacity(this.stripOpacity)
        .accessibilityLevel('no')
        .id('credits-film-strip')
      }

      // Developing credits typography (Stage 4)
      Column() {
        Column({ space: 8 }) {
          Text('Developed By')
            .fontSize(15)
            .fontColor(this.musherBlur > 4 ? '#9A7B5B' : '#C4B8A6')
            .letterSpacing(1.4)
          Text('Musher')
            .fontSize(54)
            .fontWeight(FontWeight.Lighter)
            .fontColor(this.musherBlur > 4 ? '#B69168' : '#FFF0DA')
            .letterSpacing(1.2)
        }
        .opacity(this.musherReveal)
        .blur(this.musherBlur)
        .scale({ x: 0.96 + 0.04 * this.musherReveal, y: 0.96 + 0.04 * this.musherReveal })
        .id('credits-musher')

        Divider()
          .width(36)
          .color('#756044')
          .margin({ top: 30, bottom: 30 })
          .opacity(this.donutReveal)

        Column({ space: 8 }) {
          Text('Powered By')
            .fontSize(15)
            .fontColor(this.donutBlur > 4 ? '#9A7B5B' : '#C4B8A6')
            .letterSpacing(1.4)
          Text('Donut')
            .fontSize(42)
            .fontWeight(FontWeight.Lighter)
            .fontColor(this.donutBlur > 4 ? '#B8894D' : '#EFBD70')
            .letterSpacing(1.2)
        }
        .opacity(this.donutReveal)
        .blur(this.donutBlur)
        .scale({ x: 0.96 + 0.04 * this.donutReveal, y: 0.96 + 0.04 * this.donutReveal })
        .id('credits-donut')

        Row({ space: 9 }) {
          Text('With')
            .fontSize(16)
            .fontColor('#C4B8A6')
          Text('❤️')
            .fontSize(23)
            .scale({ x: this.heartbeat, y: this.heartbeat })
        }
        .margin({ top: 26 })
        .opacity(this.heartReveal)
        .blur(this.heartBlur)
        .id('credits-heart')
      }
      .width('100%')
      .padding({ left: 28, right: 28 })
      .alignItems(HorizontalAlign.Center)

      // Enlarger warm-white flash (Stage 3)
      if (this.flashOpacity > 0) {
        Column() {}
          .width('100%')
          .height('100%')
          .backgroundColor('#FFF6E6')
          .opacity(this.flashOpacity)
          .accessibilityLevel('no')
          .id('credits-flash')
      }

      // Existing dismiss button
      Button('关闭', { type: ButtonType.Normal })
        .fontSize(14)
        .fontColor('#B9AC98')
        .width(72)
        .height(44)
        .backgroundColor('#20201F')
        .borderRadius(22)
        .position({ x: '50%', y: '88%' })
        .translate({ x: -36 })
        .onClick(() => this.close())
        .accessibilityText('关闭')
        .id('credits-close')
    }
    .width('100%')
    .height('100%')
    .opacity(this.sceneOpacity)
    .backgroundColor('#0B0A0C')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .onClick(() => this.close())
    .id('credits-scene')
  }
}
