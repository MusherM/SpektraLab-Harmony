import { common } from '@kit.AbilityKit';
import { accessibility } from '@kit.AccessibilityKit';
import { curves, window } from '@kit.ArkUI';
import { vibrator } from '@kit.SensorServiceKit';
import {
  buildCreditsTimeline,
  computeNextHeartbeatDelayMs,
  CREDITS_EXIT_TRANSITION_MS,
  CREDITS_HEARTBEAT_S1_DOWN_MS,
  CREDITS_HEARTBEAT_S1_UP_MS,
  CREDITS_HEARTBEAT_S2_DELAY_MS,
  CREDITS_HEARTBEAT_S2_DOWN_MS,
  CREDITS_HEARTBEAT_S2_UP_MS,
  CreditsTimeline,
  REFRESH_DARKROOM_WINDOW_METRICS
} from '../common/CreditsRules';

interface BokehMoteSpec {
  id: string;
  xPercent: string;
  yPercent: string;
  sizeVp: number;
  coreColor: string;
  midColor: string;
  edgeColor: string;
  baseOpacity: number;
  layer: number;
}

const ECLIPSE_ANGLE_DEG: number = 44.1;
const ECLIPSE_BOX_VP: number = 320;
const ECLIPSE_DISK_VP: number = 144;
let creditsImmersiveSession: number = 0;

const BOKEH_MOTES: BokehMoteSpec[] = [
  { id: 'm1', xPercent: '24%', yPercent: '22%', sizeVp: 5, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.42, layer: 0 },
  { id: 'm2', xPercent: '74%', yPercent: '20%', sizeVp: 4, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.36, layer: 1 },
  { id: 'm3', xPercent: '18%', yPercent: '34%', sizeVp: 6, coreColor: '#B8EC6A3A', midColor: '#38EC6A3A', edgeColor: '#00EC6A3A', baseOpacity: 0.34, layer: 1 },
  { id: 'm4', xPercent: '81%', yPercent: '33%', sizeVp: 4.5, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.38, layer: 0 },
  { id: 'm5', xPercent: '31%', yPercent: '40%', sizeVp: 3.5, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.30, layer: 0 },
  { id: 'm6', xPercent: '69%', yPercent: '42%', sizeVp: 5.5, coreColor: '#B8EC6A3A', midColor: '#38EC6A3A', edgeColor: '#00EC6A3A', baseOpacity: 0.32, layer: 1 },
  { id: 'm7', xPercent: '21%', yPercent: '54%', sizeVp: 4, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.28, layer: 1 },
  { id: 'm8', xPercent: '78%', yPercent: '56%', sizeVp: 5, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.30, layer: 0 },
  { id: 'm9', xPercent: '36%', yPercent: '27%', sizeVp: 3, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.44, layer: 1 },
  { id: 'm10', xPercent: '63%', yPercent: '28%', sizeVp: 3.5, coreColor: '#B8EC6A3A', midColor: '#38EC6A3A', edgeColor: '#00EC6A3A', baseOpacity: 0.40, layer: 0 },
  { id: 'm11', xPercent: '28%', yPercent: '66%', sizeVp: 4.5, coreColor: '#B8EC6A3A', midColor: '#38EC6A3A', edgeColor: '#00EC6A3A', baseOpacity: 0.22, layer: 0 },
  { id: 'm12', xPercent: '71%', yPercent: '68%', sizeVp: 3.5, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.24, layer: 1 },
  { id: 'm13', xPercent: '44%', yPercent: '18%', sizeVp: 3, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.35, layer: 0 },
  { id: 'm14', xPercent: '58%', yPercent: '74%', sizeVp: 4, coreColor: '#CCFAD08A', midColor: '#44FAD08A', edgeColor: '#00FAD08A', baseOpacity: 0.20, layer: 1 }
];

@Entry
@Component
struct Credits {
  @State private sceneWidthVp: number = 360;
  @State private sceneHeightVp: number = 780;

  // Stage 1: Pure anamorphic visible spectrum prism (100% GPU compositor transforms)
  @State private prismOpacity: number = 0;
  @State private prismScaleX: number = 0.08;
  @State private prismScaleY: number = 0.22;
  @State private causticOpacity: number = 0;

  // Stage 2 & 3: Iconic SpektraLab Halation Eclipse (100% GPU compositor transforms)
  @State private eclipseOpacity: number = 0;
  @State private eclipseScale: number = 0.12;
  @State private eclipseOffsetY: number = 0;
  @State private shadowSlideY: number = ECLIPSE_DISK_VP * 1.15;
  @State private diamondFlash: number = 0;
  @State private diamondScaleX: number = 0.72;
  @State private coronaBreath: number = 1.0;

  // Stage 3 & 4: Ambient warm top glow + bokeh dust layers
  @State private ambientOpacity: number = 0;
  @State private motesOpacity: number = 0;
  @State private motesDriftNearY: number = 0;
  @State private motesDriftFarY: number = 0;

  // Stage 4: Optical-settle credits typography (zero per-frame dynamic blur!)
  @State private brandReveal: number = 0;
  @State private musherReveal: number = 0;
  @State private dividerReveal: number = 0;
  @State private donutReveal: number = 0;
  @State private heartReveal: number = 0;
  @State private heartbeat: number = 0.88;
  @State private heartGlow: number = 0.45;
  @StorageProp('appInForeground') private appInForeground: boolean = true;

  private timers: number[] = [];
  private heartbeatTimers: number[] = [];
  private active: boolean = false;
  private pageVisible: boolean = false;
  private closing: boolean = false;
  private heartbeatArmed: boolean = false;
  private heartbeatOriginMs: number = 0;
  private heartbeatCycleIndex: number = 0;
  private reducedMotion: boolean = false;
  private enteredAtMs: number = 0;
  private softHapticSupported: boolean = false;
  private hardHapticSupported: boolean = false;
  private mainWindow: window.Window | undefined = undefined;
  private abilityContext?: common.UIAbilityContext;
  private barRestored: boolean = false;
  private immersiveSession: number = 0;

  pageTransition() {
    PageTransitionEnter({ type: RouteType.Push, duration: 280, curve: Curve.EaseOut })
      .translate({ x: 0, y: 0 })
      .scale({ x: 1, y: 1 })
      .opacity(0);
    PageTransitionExit({ type: RouteType.Pop, duration: CREDITS_EXIT_TRANSITION_MS, curve: Curve.EaseInOut })
      .translate({ x: 0, y: 0 })
      .scale({ x: 1, y: 1 })
      .opacity(0);
  }

  private unfreezeWindowMetrics(session: number = this.immersiveSession): void {
    if (session !== creditsImmersiveSession) return;
    AppStorage.setOrCreate('creditsImmersive', false);
    this.abilityContext?.eventHub.emit(REFRESH_DARKROOM_WINDOW_METRICS);
  }

  private restoreSystemBars(): void {
    if (this.barRestored) return;
    this.barRestored = true;
    const session = this.immersiveSession;
    const unfreeze = (): void => {
      setTimeout(() => {
        this.unfreezeWindowMetrics(session);
      }, 220);
    };
    try {
      const win = this.mainWindow;
      if (win) {
        win.setWindowSystemBarEnable(['status', 'navigation']).then(unfreeze).catch(unfreeze);
      } else {
        unfreeze();
      }
    } catch (_) {
      unfreeze();
    }
  }

  aboutToAppear(): void {
    this.active = true;
    this.pageVisible = true;
    this.barRestored = false;
    this.heartbeatArmed = false;
    this.enteredAtMs = Date.now();
    const session = ++creditsImmersiveSession;
    this.immersiveSession = session;
    // Freeze darkroom safe-area insets while immersive so underlying Index never stretches or shrinks on exit
    AppStorage.setOrCreate('creditsImmersive', true);
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.abilityContext = context;
    try {
      window.getLastWindow(context).then((win: window.Window) => {
        if (!this.active || this.closing || session !== creditsImmersiveSession) return;
        this.mainWindow = win;
        win.setWindowSystemBarEnable([]).catch(() => {});
      }).catch(() => {
        if (this.active && !this.closing) this.unfreezeWindowMetrics(session);
      });
    } catch (_) {
      this.unfreezeWindowMetrics(session);
    }

    this.prepareHaptics();
    this.reducedMotion = this.detectReducedMotion();
    const timeline = buildCreditsTimeline(this.reducedMotion);
    this.runTimeline(timeline);
  }

  onPageShow(): void {
    this.pageVisible = true;
    if (this.active && !this.closing && !this.reducedMotion && this.heartbeatArmed && this.heartbeatTimers.length === 0) {
      this.startHeartbeatLoop();
    }
  }

  onPageHide(): void {
    this.pageVisible = false;
    this.clearHeartbeatTimers();
    this.stopHaptics();
    this.heartbeat = 1.0;
    this.heartGlow = 0.45;
  }

  aboutToDisappear(): void {
    this.active = false;
    this.pageVisible = false;
    this.clearTimers();
    this.stopHaptics();
    this.restoreSystemBars();
  }

  onBackPress(): boolean {
    this.close();
    return true;
  }

  private detectReducedMotion(): boolean {
    try {
      if (accessibility.isAnimationReduceEnabledSync()) return true;
    } catch (_) {}
    return false;
  }

  private prepareHaptics(): void {
    try {
      vibrator.isSupportEffect(vibrator.HapticFeedback.EFFECT_SOFT).then((ok: boolean) => {
        this.softHapticSupported = ok;
      }).catch(() => {});
    } catch (_) {}
    try {
      vibrator.isSupportEffect(vibrator.HapticFeedback.EFFECT_HARD).then((ok: boolean) => {
        this.hardHapticSupported = ok;
      }).catch(() => {});
    } catch (_) {}
  }

  private stopHaptics(): void {
    try {
      vibrator.stopVibration().catch(() => {});
    } catch (_) {}
  }

  private pulseSoft(): void {
    if (!this.active || this.closing) return;
    try {
      if (this.softHapticSupported) {
        vibrator.startVibration(
          { type: 'preset', effectId: vibrator.HapticFeedback.EFFECT_SOFT, count: 1 },
          { usage: 'touch' }
        ).catch(() => {});
      } else {
        vibrator.startVibration({ type: 'time', duration: 10 }, { usage: 'touch' }).catch(() => {});
      }
    } catch (_) {}
  }

  private pulseHeavy(): void {
    if (!this.active || this.closing) return;
    try {
      if (this.hardHapticSupported) {
        vibrator.startVibration(
          { type: 'preset', effectId: vibrator.HapticFeedback.EFFECT_HARD, count: 1 },
          { usage: 'touch' }
        ).catch(() => {});
      } else {
        vibrator.startVibration({ type: 'time', duration: 28 }, { usage: 'touch' }).catch(() => {});
      }
    } catch (_) {}
  }

  private pulseHeartbeat(isPrimary: boolean): void {
    if (!this.active || !this.pageVisible || !this.appInForeground || this.closing) return;
    try {
      if (isPrimary) {
        if (this.hardHapticSupported) {
          vibrator.startVibration(
            { type: 'preset', effectId: vibrator.HapticFeedback.EFFECT_HARD, count: 1, intensity: 76 },
            { usage: 'touch' }
          ).catch(() => {});
        } else if (this.softHapticSupported) {
          vibrator.startVibration(
            { type: 'preset', effectId: vibrator.HapticFeedback.EFFECT_SOFT, count: 1, intensity: 95 },
            { usage: 'touch' }
          ).catch(() => {});
        } else {
          vibrator.startVibration({ type: 'time', duration: 22 }, { usage: 'touch' }).catch(() => {});
        }
      } else {
        if (this.softHapticSupported) {
          vibrator.startVibration(
            { type: 'preset', effectId: vibrator.HapticFeedback.EFFECT_SOFT, count: 1, intensity: 54 },
            { usage: 'touch' }
          ).catch(() => {});
        } else {
          vibrator.startVibration({ type: 'time', duration: 12 }, { usage: 'touch' }).catch(() => {});
        }
      }
    } catch (_) {}
  }

  private crestOffsetY(): number {
    return -this.sceneHeightVp * 0.21;
  }

  private crestScale(): number {
    const minSide = Math.min(this.sceneWidthVp, this.sceneHeightVp);
    const targetDisk = Math.min(54, minSide * 0.138);
    return Math.max(0.28, Math.min(0.42, targetDisk / ECLIPSE_DISK_VP));
  }

  private heroScale(): number {
    const minSide = Math.min(this.sceneWidthVp, this.sceneHeightVp);
    const targetDisk = Math.min(156, minSide * 0.39);
    return Math.max(0.75, Math.min(1.12, targetDisk / ECLIPSE_DISK_VP));
  }

  private runTimeline(timeline: CreditsTimeline): void {
    if (timeline.reducedMotion) {
      this.eclipseScale = this.crestScale();
      this.eclipseOffsetY = this.crestOffsetY();
      this.shadowSlideY = ECLIPSE_DISK_VP * 0.54;
      this.heartbeat = 1;

      this.later(40, () => {
        this.eclipseOffsetY = this.crestOffsetY();
        this.eclipseScale = this.crestScale();
        this.getUIContext().animateTo({ duration: 520, curve: Curve.EaseOut }, () => {
          this.eclipseOpacity = 1;
          this.ambientOpacity = 0.85;
        });
      });
      this.later(timeline.brandRevealMs, () => {
        this.getUIContext().animateTo({ duration: 520, curve: Curve.EaseOut }, () => {
          this.brandReveal = 1;
        });
      });
      this.later(timeline.developMusherMs, () => {
        this.getUIContext().animateTo({ duration: 600, curve: Curve.EaseOut }, () => {
          this.musherReveal = 1;
        });
      });
      this.later(timeline.dividerRevealMs, () => {
        this.getUIContext().animateTo({ duration: 520, curve: Curve.EaseOut }, () => {
          this.dividerReveal = 1;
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
      return;
    }

    // Haptics aligned with key optical beats
    for (let i = 0; i < timeline.hapticEvents.length; i++) {
      const ev = timeline.hapticEvents[i];
      this.later(ev.delayMs, () => {
        if (ev.heavy) this.pulseHeavy();
        else this.pulseSoft();
      });
    }

    // Stage 1: Pure anamorphic visible spectrum prism bloom -> collapse
    this.later(timeline.prismStartMs, () => {
      this.getUIContext().animateTo(
        { duration: timeline.prismPeakMs - timeline.prismStartMs, curve: curves.cubicBezierCurve(0.16, 1.0, 0.30, 1.0) },
        () => {
          this.prismOpacity = 1;
          this.prismScaleX = 1.0;
          this.prismScaleY = 1.0;
        }
      );
    });
    this.later(420, () => {
      this.getUIContext().animateTo({ duration: 480, curve: Curve.EaseOut }, () => {
        this.causticOpacity = 1;
      });
    });
    this.later(1180, () => {
      this.getUIContext().animateTo(
        { duration: timeline.prismEndMs - 1180, curve: curves.cubicBezierCurve(0.76, 0.0, 0.24, 1.0) },
        () => {
          this.prismOpacity = 0;
          this.prismScaleX = 0.08;
          this.prismScaleY = 0.52;
          this.causticOpacity = 0;
        }
      );
    });

    // Stage 2: Iconic Halation Eclipse birth -> diagonal shadow sweep -> diamond-ring glint
    this.later(timeline.eclipseStartMs, () => {
      const targetHero = this.heroScale();
      this.getUIContext().animateTo(
        { duration: 800, curve: curves.cubicBezierCurve(0.16, 1.0, 0.30, 1.0) },
        () => {
          this.eclipseOpacity = 1;
          this.eclipseScale = targetHero;
        }
      );
    });
    this.later(timeline.eclipseShadowStartMs, () => {
      this.getUIContext().animateTo(
        { duration: timeline.eclipseLockMs - timeline.eclipseShadowStartMs, curve: curves.cubicBezierCurve(0.45, 0.0, 0.55, 1.0) },
        () => {
          this.shadowSlideY = ECLIPSE_DISK_VP * 0.54;
        }
      );
    });
    this.later(timeline.eclipseLockMs - 180, () => {
      this.getUIContext().animateTo({ duration: 180, curve: Curve.EaseOut }, () => {
        this.diamondFlash = 1;
        this.diamondScaleX = 1.24;
      });
    });
    this.later(timeline.eclipseLockMs, () => {
      this.getUIContext().animateTo({ duration: 540, curve: Curve.EaseOut }, () => {
        this.diamondFlash = 0;
        this.diamondScaleX = 0.92;
      });
    });

    // Stage 3: Single GPU-composited ascent into top brand crest + warm ambient glow + gentle motes
    this.later(timeline.eclipseAscentStartMs, () => {
      const targetCrestScale = this.crestScale();
      const targetCrestY = this.crestOffsetY();
      this.getUIContext().animateTo(
        {
          duration: timeline.eclipseAscentEndMs - timeline.eclipseAscentStartMs,
          curve: curves.cubicBezierCurve(0.76, 0.0, 0.24, 1.0)
        },
        () => {
          this.eclipseScale = targetCrestScale;
          this.eclipseOffsetY = targetCrestY;
        }
      );
      this.getUIContext().animateTo({ duration: 1300, curve: Curve.EaseOut }, () => {
        this.ambientOpacity = 1;
      });
    });

    // Gentle corona breath & 2 GPU-translated dust layers (zero per-frame JS work!)
    this.later(timeline.eclipseAscentEndMs + 80, () => {
      this.getUIContext().animateTo(
        { duration: 2200, iterations: -1, playMode: PlayMode.Alternate, curve: Curve.EaseInOut },
        () => {
          this.coronaBreath = 1.05;
        }
      );
    });
    this.later(3300, () => {
      this.getUIContext().animateTo({ duration: 1200, curve: Curve.EaseOut }, () => {
        this.motesOpacity = 1;
      });
      this.getUIContext().animateTo(
        { duration: 6400, iterations: -1, playMode: PlayMode.Alternate, curve: Curve.EaseInOut },
        () => {
          this.motesDriftNearY = -28;
          this.motesDriftFarY = -16;
        }
      );
    });

    // Stage 4: Silky GPU-composited optical-settle credits (opacity + scale + translate, zero dynamic blur!)
    const settleCurve = curves.cubicBezierCurve(0.22, 1.0, 0.36, 1.0);
    this.later(timeline.brandRevealMs, () => {
      this.getUIContext().animateTo({ duration: 820, curve: settleCurve }, () => {
        this.brandReveal = 1;
      });
    });
    this.later(timeline.developMusherMs, () => {
      this.getUIContext().animateTo({ duration: 960, curve: settleCurve }, () => {
        this.musherReveal = 1;
      });
    });
    this.later(timeline.dividerRevealMs, () => {
      this.getUIContext().animateTo({ duration: 760, curve: settleCurve }, () => {
        this.dividerReveal = 1;
      });
    });
    this.later(timeline.developDonutMs, () => {
      this.getUIContext().animateTo({ duration: 920, curve: settleCurve }, () => {
        this.donutReveal = 1;
      });
    });
    this.later(timeline.developHeartMs, () => {
      this.getUIContext().animateTo({ duration: 760, curve: curves.springMotion(0.55, 0.78) }, () => {
        this.heartReveal = 1;
        this.heartbeat = 1;
      });
    });

    // Phase-locked 40 BPM lub-dub heartbeat loop synced 1:1 with linear-motor haptics
    this.later(timeline.heartbeatStartMs, () => {
      this.heartbeatArmed = true;
      this.startHeartbeatLoop();
    });
  }

  private clearHeartbeatTimers(): void {
    for (let i = 0; i < this.heartbeatTimers.length; i++) {
      clearTimeout(this.heartbeatTimers[i]);
    }
    this.heartbeatTimers = [];
  }

  private scheduleHeartbeatStep(delay: number, action: () => void): void {
    const id = setTimeout(() => {
      if (!this.active || !this.pageVisible || this.closing) return;
      try {
        action();
      } catch (_) {}
    }, delay);
    this.heartbeatTimers.push(id);
  }

  private startHeartbeatLoop(): void {
    if (!this.active || !this.pageVisible || this.closing || this.reducedMotion) return;
    this.heartbeatOriginMs = Date.now();
    this.heartbeatCycleIndex = 0;
    this.runHeartbeatBeat();
  }

  private runHeartbeatBeat(): void {
    if (!this.active || !this.pageVisible || this.closing) return;
    this.clearHeartbeatTimers();

    // S1 ("Lub"): primary systolic expansion + primary haptic fired in the exact same tick
    this.pulseHeartbeat(true);
    this.getUIContext().animateTo({ duration: CREDITS_HEARTBEAT_S1_UP_MS, curve: Curve.EaseOut }, () => {
      this.heartbeat = 1.18;
      this.heartGlow = 1.0;
    });
    this.scheduleHeartbeatStep(CREDITS_HEARTBEAT_S1_UP_MS, () => {
      this.getUIContext().animateTo({ duration: CREDITS_HEARTBEAT_S1_DOWN_MS, curve: Curve.EaseInOut }, () => {
        this.heartbeat = 1.01;
        this.heartGlow = 0.56;
      });
    });

    // S2 ("Dub"): secondary valve-closure pulse + softer echo haptic fired in the exact same tick
    this.scheduleHeartbeatStep(CREDITS_HEARTBEAT_S2_DELAY_MS, () => {
      this.pulseHeartbeat(false);
      this.getUIContext().animateTo({ duration: CREDITS_HEARTBEAT_S2_UP_MS, curve: Curve.EaseOut }, () => {
        this.heartbeat = 1.10;
        this.heartGlow = 0.80;
      });
    });
    this.scheduleHeartbeatStep(CREDITS_HEARTBEAT_S2_DELAY_MS + CREDITS_HEARTBEAT_S2_UP_MS, () => {
      this.getUIContext().animateTo({ duration: CREDITS_HEARTBEAT_S2_DOWN_MS, curve: Curve.EaseOut }, () => {
        this.heartbeat = 1.0;
        this.heartGlow = 0.45;
      });
    });

    // Phase-locked next 40 BPM beat (exact 1500ms period from origin, zero cumulative drift)
    this.heartbeatCycleIndex++;
    const nextDelay = computeNextHeartbeatDelayMs(this.heartbeatOriginMs, this.heartbeatCycleIndex, Date.now());
    this.scheduleHeartbeatStep(nextDelay, () => {
      this.runHeartbeatBeat();
    });
  }

  private later(delay: number, action: () => void): void {
    const id = setTimeout(() => {
      if (!this.active || this.closing) return;
      try {
        action();
      } catch (_) {}
    }, delay);
    this.timers.push(id);
  }

  private clearTimers(): void {
    for (let i = 0; i < this.timers.length; i++) {
      clearTimeout(this.timers[i]);
    }
    this.timers = [];
    this.clearHeartbeatTimers();
  }

  private close(): void {
    if (this.closing || !this.active) return;
    this.closing = true;
    this.clearTimers();
    this.stopHaptics();
    this.restoreSystemBars();
    try {
      this.getUIContext().getRouter().back();
    } catch (_) {}
  }

  @Builder
  anamorphicSpectrumPrism() {
    Stack({ alignContent: Alignment.Center }) {
      // Soft stretched left ice-cyan lobe
      Circle()
        .width(210)
        .height(210)
        .fill(Color.Transparent)
        .radialGradient({
          center: ['50%', '50%'],
          radius: 105,
          colors: [['#543A86D4', 0.0], ['#2E3A86D4', 0.36], ['#0C3A86D4', 0.70], ['#003A86D4', 1.0]]
        })
        .scale({ x: 1.05, y: 0.42 })
        .translate({ x: -82 })

      // Soft stretched warm amber-gold center peak
      Circle()
        .width(220)
        .height(220)
        .fill(Color.Transparent)
        .radialGradient({
          center: ['50%', '50%'],
          radius: 110,
          colors: [['#80FFF0C8', 0.0], ['#4EF8BA62', 0.32], ['#16E26224', 0.66], ['#00E26224', 1.0]]
        })
        .scale({ x: 1.15, y: 0.44 })
        .translate({ x: 8 })

      // Soft stretched fiery orange-crimson right lobe
      Circle()
        .width(210)
        .height(210)
        .fill(Color.Transparent)
        .radialGradient({
          center: ['50%', '50%'],
          radius: 105,
          colors: [['#5CE85C20', 0.0], ['#30CC220E', 0.40], ['#0D961208', 0.72], ['#008C0E08', 1.0]]
        })
        .scale({ x: 1.05, y: 0.42 })
        .translate({ x: 86 })

      // Soft prismatic dispersion ribbon
      Row() {}
        .width('92%')
        .height(9)
        .borderRadius(5)
        .linearGradient({
          direction: GradientDirection.Right,
          colors: [
            ['#004870D4', 0.0],
            ['#5568B2E8', 0.18],
            ['#66C4E0CE', 0.38],
            ['#90FFF0C0', 0.54],
            ['#75FC7E30', 0.74],
            ['#40D42A12', 0.90],
            ['#008C0E08', 1.0]
          ]
        })

      // Razor-fine central optical slit
      Row() {}
        .width('92%')
        .height(1.8)
        .linearGradient({
          direction: GradientDirection.Right,
          colors: [
            ['#004870D4', 0.0],
            ['#CC68B2E8', 0.18],
            ['#DCF0FAF0', 0.38],
            ['#FFFFF4CE', 0.54],
            ['#ECFC7E30', 0.74],
            ['#8AD42A12', 0.90],
            ['#008C0E08', 1.0]
          ]
        })

      // Ultra-delicate mirrored chromatic caustics
      Row() {}
        .width('64%')
        .height(0.8)
        .translate({ y: -15 })
        .opacity(this.causticOpacity * 0.24)
        .linearGradient({
          direction: GradientDirection.Right,
          colors: [['#0068B2E8', 0.0], ['#908AC4EA', 0.28], ['#CCFFEAB8', 0.54], ['#90F27834', 0.78], ['#00D42A12', 1.0]]
        })

      Row() {}
        .width('56%')
        .height(0.8)
        .translate({ y: 15 })
        .opacity(this.causticOpacity * 0.22)
        .linearGradient({
          direction: GradientDirection.Right,
          colors: [['#0068B2E8', 0.0], ['#908AC4EA', 0.28], ['#CCFFEAB8', 0.54], ['#90F27834', 0.78], ['#00D42A12', 1.0]]
        })
    }
    .width('100%')
    .height(140)
    .position({ x: '0%', y: '44.5%' })
    .translate({ y: -70 })
    .scale({ x: this.prismScaleX, y: this.prismScaleY })
    .opacity(this.prismOpacity)
    .accessibilityLevel('no')
    .id('credits-prism')
  }

  @Builder
  halationEclipse() {
    Stack({ alignContent: Alignment.Center }) {
      // Layer 1: Wide CineStill-style crimson-orange halation corona biased to sunlit upper crescent
      Circle()
        .width(ECLIPSE_BOX_VP)
        .height(ECLIPSE_BOX_VP)
        .fill(Color.Transparent)
        .radialGradient({
          center: ['50%', '43%'],
          radius: ECLIPSE_BOX_VP * 0.50,
          colors: [
            ['#88FF761C', 0.0],
            ['#68E43008', 0.30],
            ['#2A9C1404', 0.58],
            ['#0C5C0A04', 0.82],
            ['#003C0402', 1.0]
          ]
        })
        .scale({ x: this.coronaBreath, y: this.coronaBreath })

      // Layer 2: Tight fiery orange-amber rim halo hugging sunlit edge
      Circle()
        .width(206)
        .height(206)
        .fill(Color.Transparent)
        .radialGradient({
          center: ['50%', '45%'],
          radius: 103,
          colors: [
            ['#CCFFD67E', 0.0],
            ['#B0FF5810', 0.48],
            ['#44CC1804', 0.78],
            ['#00960C02', 1.0]
          ]
        })

      // Layer 3: Clipped solar cream-gold disk + sliding diagonal occulting shadow
      Stack({ alignContent: Alignment.Top }) {
        Column() {}
          .width('100%')
          .height('100%')
          .radialGradient({
            center: ['50%', '36%'],
            radius: ECLIPSE_DISK_VP * 0.58,
            colors: [
              ['#FFFFF9E0', 0.0],
              ['#FFFFE29C', 0.56],
              ['#FFFCB458', 0.86],
              ['#FFF07222', 1.0]
            ]
          })

        // Sliding occulting dark disk (strictly clipped inside solar circle!)
        Column() {
          Row() {}
            .width('100%')
            .height(9)
            .linearGradient({
              direction: GradientDirection.Bottom,
              colors: [['#00060507', 0.0], ['#F5080607', 0.55], ['#FF050406', 1.0]]
            })
          Column() {}
            .width('100%')
            .layoutWeight(1)
            .backgroundColor('#050406')
        }
        .width(ECLIPSE_DISK_VP + 24)
        .height(ECLIPSE_DISK_VP + 24)
        .translate({ y: this.shadowSlideY })
      }
      .width(ECLIPSE_DISK_VP)
      .height(ECLIPSE_DISK_VP)
      .borderRadius(ECLIPSE_DISK_VP / 2)
      .clip(true)

      // Layer 4: Diamond-ring optical diffraction seam + twin cusp glints along the diagonal cut
      Stack({ alignContent: Alignment.Center }) {
        Row() {}
          .width(280)
          .height(1.8)
          .linearGradient({
            direction: GradientDirection.Right,
            colors: [
              ['#00FFCE80', 0.0],
              ['#66FFE0A8', 0.30],
              ['#E6FFF8E0', 0.50],
              ['#66FFE0A8', 0.70],
              ['#00FFCE80', 1.0]
            ]
          })
          .scale({ x: this.diamondScaleX, y: 1 })

        Circle()
          .width(86)
          .height(86)
          .fill(Color.Transparent)
          .radialGradient({
            center: ['50%', '50%'],
            radius: 43,
            colors: [['#F5FFFAE8', 0.0], ['#88FFC872', 0.26], ['#30EA4816', 0.60], ['#00EA4816', 1.0]]
          })
          .translate({ x: -ECLIPSE_DISK_VP * 0.495 })

        Circle()
          .width(86)
          .height(86)
          .fill(Color.Transparent)
          .radialGradient({
            center: ['50%', '50%'],
            radius: 43,
            colors: [['#F5FFFAE8', 0.0], ['#88FFC872', 0.26], ['#30EA4816', 0.60], ['#00EA4816', 1.0]]
          })
          .translate({ x: ECLIPSE_DISK_VP * 0.495 })
      }
      .width(300)
      .height(90)
      .translate({ y: ECLIPSE_DISK_VP * 0.055 })
      .opacity(this.diamondFlash)
    }
    .width(ECLIPSE_BOX_VP)
    .height(ECLIPSE_BOX_VP)
    .rotate({ angle: ECLIPSE_ANGLE_DEG })
    .scale({ x: this.eclipseScale, y: this.eclipseScale })
    .position({ x: '50%', y: '44.5%' })
    .translate({ x: -ECLIPSE_BOX_VP / 2, y: -ECLIPSE_BOX_VP / 2 + this.eclipseOffsetY })
    .opacity(this.eclipseOpacity)
    .accessibilityLevel('no')
    .id('credits-eclipse')
  }

  @Builder
  bokehMotesLayer(layerIndex: number, driftY: number) {
    Stack() {
      ForEach(BOKEH_MOTES.filter((item: BokehMoteSpec) => item.layer === layerIndex), (spec: BokehMoteSpec) => {
        Circle()
          .width(spec.sizeVp)
          .height(spec.sizeVp)
          .fill(Color.Transparent)
          .radialGradient({
            center: ['50%', '50%'],
            radius: spec.sizeVp / 2,
            colors: [[spec.coreColor, 0.0], [spec.midColor, 0.45], [spec.edgeColor, 1.0]]
          })
          .position({ x: spec.xPercent, y: spec.yPercent })
          .opacity(spec.baseOpacity)
      }, (spec: BokehMoteSpec) => spec.id)
    }
    .width('100%')
    .height('100%')
    .translate({ y: driftY })
    .opacity(this.motesOpacity)
    .accessibilityLevel('no')
  }

  @Builder
  sculptedCrimsonHeart() {
    Stack({ alignContent: Alignment.Center }) {
      Circle()
        .width(44)
        .height(44)
        .fill(Color.Transparent)
        .radialGradient({
          center: ['50%', '50%'],
          radius: 22,
          colors: [['#80E84334', 0], ['#2ED22A1E', 0.50], ['#00D22A1E', 1]]
        })
        .opacity(this.heartGlow)

      SymbolGlyph($r('sys.symbol.heart_fill'))
        .fontSize(17)
        .fontColor(['#E84539'])
    }
    .width(24)
    .height(24)
    .scale({ x: this.heartbeat, y: this.heartbeat })
    .accessibilityText('❤️')
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // Warm atmospheric top-down eclipse ambient field (single cached GPU gradient layer)
      Column() {}
        .width('100%')
        .height('100%')
        .radialGradient({
          center: ['50%', '26%'],
          radius: '58%',
          colors: [['#28EE8834', 0.0], ['#12B83A14', 0.44], ['#00040406', 1.0]]
        })
        .scale({ x: this.coronaBreath, y: this.coronaBreath })
        .opacity(this.ambientOpacity)
        .accessibilityLevel('no')
        .id('credits-ambient-glow')

      // Two GPU-translated optical bokeh dust layers (zero per-frame JS work)
      if (!this.reducedMotion) {
        this.bokehMotesLayer(0, this.motesDriftNearY)
        this.bokehMotesLayer(1, this.motesDriftFarY)
      }

      // Stage 1: Pure anamorphic visible spectrum prism
      if (!this.reducedMotion) {
        this.anamorphicSpectrumPrism()
      }

      // Stage 2 & 3: SpektraLab Halation Eclipse bloom -> crest ascent
      this.halationEclipse()

      // Brand signature below ascended Eclipse crest
      Text() {
        Span('Spektra').fontColor('#EFECE6')
        Span('Lab').fontColor('#EFBD70')
      }
      .fontSize(15.5)
      .fontWeight(FontWeight.Medium)
      .letterSpacing(1.2)
      .position({ x: '0%', y: '31.5%' })
      .width('100%')
      .textAlign(TextAlign.Center)
      .translate({ y: (1 - this.brandReveal) * 8 })
      .scale({ x: 0.97 + 0.03 * this.brandReveal, y: 0.97 + 0.03 * this.brandReveal })
      .opacity(this.brandReveal * 0.94)
      .id('credits-wordmark')

      // Optical-settle credits lockup
      Column() {
        Column({ space: 6 }) {
          Text('Developed By')
            .fontSize(12.5)
            .fontWeight(FontWeight.Medium)
            .fontColor('#A89B8D')
            .letterSpacing(2.8)
          Text('Musher')
            .fontSize(52)
            .fontWeight(FontWeight.Lighter)
            .fontColor('#FBF2E4')
            .letterSpacing(1.5)
            .textShadow({ radius: 14, color: '#38FFCE8A', offsetX: 0, offsetY: 0 })
        }
        .alignItems(HorizontalAlign.Center)
        .translate({ y: (1 - this.musherReveal) * 12 })
        .scale({ x: 0.965 + 0.035 * this.musherReveal, y: 0.965 + 0.035 * this.musherReveal })
        .opacity(this.musherReveal)
        .id('credits-musher')

        // Prismatic hairline divider echoing opening spectrum dispersion
        Row() {}
          .width(72)
          .height(1)
          .margin({ top: 30, bottom: 30 })
          .scale({ x: Math.max(0.01, this.dividerReveal), y: 1 })
          .linearGradient({
            direction: GradientDirection.Right,
            colors: [
              ['#005498D0', 0.0],
              ['#AD74B2D6', 0.24],
              ['#FAF6CA80', 0.50],
              ['#ADE8622C', 0.76],
              ['#00D03018', 1.0]
            ]
          })
          .opacity(this.dividerReveal * 0.94)
          .accessibilityLevel('no')
          .id('credits-prism-divider')

        Column({ space: 6 }) {
          Text('Powered By')
            .fontSize(12.5)
            .fontWeight(FontWeight.Medium)
            .fontColor('#A89B8D')
            .letterSpacing(2.8)
          Text('Donut')
            .fontSize(40)
            .fontWeight(FontWeight.Lighter)
            .fontColor('#EFBD70')
            .letterSpacing(1.2)
            .textShadow({ radius: 12, color: '#42EFBD70', offsetX: 0, offsetY: 0 })
        }
        .alignItems(HorizontalAlign.Center)
        .translate({ y: (1 - this.donutReveal) * 12 })
        .scale({ x: 0.965 + 0.035 * this.donutReveal, y: 0.965 + 0.035 * this.donutReveal })
        .opacity(this.donutReveal)
        .id('credits-donut')

        Row({ space: 7 }) {
          Text('With')
            .fontSize(14.5)
            .fontColor('#C4B6A6')
          this.sculptedCrimsonHeart()
        }
        .alignItems(VerticalAlign.Center)
        .justifyContent(FlexAlign.Center)
        .margin({ top: 32 })
        .translate({ y: (1 - this.heartReveal) * 8 })
        .scale({ x: 0.96 + 0.04 * this.heartReveal, y: 0.96 + 0.04 * this.heartReveal })
        .opacity(this.heartReveal)
        .id('credits-heart')
      }
      .width('100%')
      .padding({ left: 28, right: 28 })
      .alignItems(HorizontalAlign.Center)
      .position({ x: '0%', y: '43.5%' })
    }
    .width('100%')
    .height('100%')
    .onAreaChange((_oldArea: Area, newArea: Area) => {
      const nw = Number(newArea.width);
      const nh = Number(newArea.height);
      if (Number.isFinite(nw) && nw > 0 && Number.isFinite(nh) && nh > 0) {
        this.sceneWidthVp = nw;
        this.sceneHeightVp = nh;
        if (this.reducedMotion) {
          this.eclipseOffsetY = this.crestOffsetY();
          this.eclipseScale = this.crestScale();
        }
      }
    })
    .backgroundColor('#040406')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .id('credits-scene')
  }
}
