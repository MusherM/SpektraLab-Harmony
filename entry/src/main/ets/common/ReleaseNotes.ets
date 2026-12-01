export interface ReleaseNoteSection {
  id: string;
  badge: string;
  title: string;
  summary: string;
  bullets?: string[];
  image: string;
  imageRatio: number;
  imageCaption: string;
  imageAlt?: string;
}

export interface ReleaseNoteVersionTab {
  id: string;
  version: string;
  sectionIds: string[];
}

export interface ReleaseNotesDocument {
  versionLabel: string;
  title: string;
  subtitle: string;
  lead: string;
  versions: ReleaseNoteVersionTab[];
  sections: ReleaseNoteSection[];
  confirmLabel: string;
  entryButtonLabel: string;
}

// 全部界面文案、章节正文、图注与按钮文字均严格采用文案任务 T-17（g-spektralab#123）及 2.1.0 发版文案（g-spektralab#311）定稿内容。
export const RELEASE_NOTES_DOC: ReleaseNotesDocument = {
  versionLabel: '从 0.1.0 至今 · 暗房演进记录',
  title: '更新日志',
  subtitle: '从 0.1.0 至今 · 暗房演进记录',
  lead: '自 0.1.0 首次上架以来，SpektraLab 一直在打磨鸿蒙上的胶片冲印体验。以下是历次更新与本次升级的主要内容：',
  versions: [
    {
      id: '2.1.0',
      version: '2.1.0',
      sectionIds: ['batch', 'tone']
    },
    {
      id: '2.0.0',
      version: '2.0.0',
      sectionIds: ['quality']
    },
    {
      id: '1.7-1.9',
      version: '1.7 – 1.9',
      sectionIds: ['border', 'pager']
    },
    {
      id: '0.2-1.6',
      version: '0.2 – 1.6',
      sectionIds: ['adjust']
    },
    {
      id: '0.1-1.4',
      version: '0.1 – 1.4',
      sectionIds: ['home']
    }
  ],
  sections: [
    {
      id: 'home',
      badge: '0.1 – 1.4',
      title: '暗房材料库与冲印同款',
      summary: '0.1.0 首发时即内置 25 款彩色负片、反转片、黑白胶卷与 9 款相纸及电影印片。支持横滑浏览五组经典样张与材料历史，点按「冲印同款」直接套用同组配方，并自适应折叠屏与宽屏视野。',
      image: 'release_note_01_home',
      imageRatio: 723 / 1280,
      imageCaption: '首页样张卡片展示胶卷与相纸搭配，点按「冲印同款」直接套用'
    },
    {
      id: 'adjust',
      badge: '0.2 – 1.6',
      title: 'RAW 冲印、自然测光与暗房微调',
      summary: '支持相机 RAW 原片与常见图片按原始分辨率冲印保存，统一均衡测光并自动校正华为竖拍 DNG 等 RAW 方向。提供 ±3 EV 曝光补偿与颗粒、光晕、眩光独立滑条，预览与导出采用同一套曝光策略。',
      image: 'release_note_02_adjust',
      imageRatio: 766 / 1280,
      imageCaption: '均衡测光还原自然明暗，支持曝光、颗粒、光晕与眩光精细微调'
    },
    {
      id: 'border',
      badge: '1.7 – 1.9',
      title: '自由裁切与边框实时取景',
      summary: '支持自由及常用比例裁切、90° 旋转。新增「边框」栏，41 款单格与多格拼接胶片边框可在照片上实时叠加预览；带画幅裁切的边框支持直接拖动与缩放取景框，保存成片沿用预览取景。',
      image: 'release_note_03_border',
      imageRatio: 745 / 1280,
      imageCaption: '41 款胶片边框实时叠加预览，单格与拼接画幅均可自由调整取景'
    },
    {
      id: 'pager',
      badge: '1.8 · 1.9',
      title: '扇形速选与自定义排序',
      summary: '按住底部分页指示器横向滑动，即可展开扇形卡片快速选款；常用胶片、相纸与边框均可长按拖动排序，排序会自动保存。导入、冲印与保存支持随时中断，操作更从容。',
      image: 'release_note_04_pager',
      imageRatio: 960 / 901,
      imageCaption: '按住底部指示器横滑展开扇形卡片，松手即可切换胶片、相纸或边框'
    },
    {
      id: 'quality',
      badge: '0.3 · 1.5 · 2.0',
      title: '引擎提速与输出画质设置',
      summary: '支持 JPEG、PNG、HEIF 输出格式，设置页可检查更新与重看更新日志。2.0 重构 GPU 计算与内存复用管线，RAW 导入先呈现轻量预览并在后台预解原片，切换相纸直接复用底片，并新增「高质量」与「快速」两档导出画质。',
      image: 'release_note_05_quality',
      imageRatio: 960 / 715,
      imageCaption: '可选 JPEG、PNG、HEIF 输出格式，并在「高质量」与「快速」导出间切换'
    },
    {
      id: 'batch',
      badge: '2.1 本次更新',
      title: '多图胶片条与印样总览',
      summary: '支持一次导入最多 20 张照片，后台按浏览方向提前预渲染相邻画面，翻片切换无需等待。支持「单张 / 整组」切换（整组同步材料、调色、边框与暗房效果，曝光与裁切独立），也可将单张配方按项「应用至同组」，或在「印样总览」中批量导出。',
      image: 'release_note_06_batch',
      imageRatio: 960 / 1226,
      imageCaption: '胶片条顺畅切图，支持「单张 / 整组」调整与印样总览批量导出'
    },
    {
      id: 'tone',
      badge: '2.1 本次更新',
      title: '色温、对比度与饱和度调色',
      summary: '「调整」栏新增「色温」「对比度」「饱和度」三项独立滑条，支持实时预览与单滑条一键复位。既可在胶片与相纸冲印基础上微调冷暖与反差，也可单独调整原图，并支持整组同步与按项「应用至同组」。',
      image: 'release_note_07_tone',
      imageRatio: 960 / 1398,
      imageCaption: '「调整」栏新增色温、对比度与饱和度滑条，支持独立复位与整组同步'
    }
  ],
  confirmLabel: '知道了',
  entryButtonLabel: '更新日志'
};

export function hasReleaseNotesContent(doc: ReleaseNotesDocument = RELEASE_NOTES_DOC): boolean {
  return doc.sections.length > 0;
}
