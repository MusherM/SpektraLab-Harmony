export interface ReleaseNoteSection {
  id: string;
  title: string;
  summary?: string;
  bullets?: string[];
  image?: string;
  imageRatio?: number;
  imageCaption?: string;
  imageAlt?: string;
}

export interface ReleaseNoteVersionTab {
  id: string;
  version: string;
  sectionIds: string[];
}

export interface ReleaseNotesDocument {
  title: string;
  versions: ReleaseNoteVersionTab[];
  sections: ReleaseNoteSection[];
  confirmLabel: string;
  entryButtonLabel: string;
}

// 各版本更新内容按对应正式发版 PR 与 dev/releases/*.md 逐版整理，面向用户呈现，不展开底层实现细节。
export const RELEASE_NOTES_DOC: ReleaseNotesDocument = {
  title: '更新日志',
  versions: [
    { id: '2.1.0', version: '2.1.0', sectionIds: ['v210-batch', 'v210-tone'] },
    { id: '2.0.0', version: '2.0.0', sectionIds: ['v200'] },
    { id: '1.9.0', version: '1.9.0', sectionIds: ['v190'] },
    { id: '1.8.0', version: '1.8.0', sectionIds: ['v180'] },
    { id: '1.7.0', version: '1.7.0', sectionIds: ['v170'] },
    { id: '1.6.0', version: '1.6.0', sectionIds: ['v160'] },
    { id: '1.5.0', version: '1.5.0', sectionIds: ['v150'] },
    { id: '1.4.0', version: '1.4.0', sectionIds: ['v140'] },
    { id: '1.3.0', version: '1.3.0', sectionIds: ['v130'] },
    { id: '1.2.0', version: '1.2.0', sectionIds: ['v120'] },
    { id: '1.1.0', version: '1.1.0', sectionIds: ['v110'] },
    { id: '1.0.0', version: '1.0.0', sectionIds: ['v100'] },
    { id: '0.3.0', version: '0.3.0', sectionIds: ['v030'] },
    { id: '0.2.0', version: '0.2.0', sectionIds: ['v020'] },
    { id: '0.1.0', version: '0.1.0', sectionIds: ['v010'] }
  ],
  sections: [
    {
      id: 'v210-batch',
      title: '多图胶片条与印样总览',
      summary: '一次最多导入 20 张照片，支持底部胶片条切图、「单张 / 整组」切换（整组同步材料、调色、边框与暗房效果，曝光与裁切独立）、按项「应用至同组」及「印样总览」批量导出；选用胶片后，后台按浏览方向优先预渲染整组照片，降低批量预览的内存占用，切图更快。',
      image: 'release_note_06_batch',
      imageRatio: 960 / 1226,
      imageCaption: '胶片条顺畅切图，支持「单张 / 整组」调整与印样总览批量导出'
    },
    {
      id: 'v210-tone',
      title: '色温、对比度与饱和度调色',
      summary: '「调整」栏新增「色温」「对比度」「饱和度」独立滑条，支持实时预览与单滑条一键复位。既可在胶片与相纸冲印基础上微调冷暖与反差，也可单独调整原图，并支持整组同步与导出。',
      image: 'release_note_07_tone',
      imageRatio: 960 / 1398,
      imageCaption: '「调整」栏新增色温、对比度与饱和度滑条，支持独立复位与整组同步'
    },
    {
      id: 'v200',
      title: '冲印提速与导出画质选项',
      bullets: [
        '冲印与导出提速：优化冲印计算与缓存复用，完整画质冲印和导出速度明显加快，成片画质保持无损一致。',
        '更快预览与复用底片：RAW 照片先以轻量预览快速进入编辑，同时在后台预解原片；更换相纸直接复用已冲印底片，减少重复等待。',
        '导出画质选项：设置页新增「导出画质」，可在无损的「高质量」与更快的「快速」模式之间切换。'
      ],
      image: 'release_note_05_quality',
      imageRatio: 960 / 715,
      imageCaption: '设置页可在「高质量」与「快速」两档导出画质间切换'
    },
    {
      id: 'v190',
      title: '扇形速选、多格取景与可中断操作',
      bullets: [
        '扇形卡片速选：按住胶片、相纸或边框的分页指示器横滑，展开扇形卡片快速选款，松手即应用。',
        '多格边框取景：拼接边框同样支持拖动和缩放取景，多个开口共享取景，保存沿用预览构图。',
        '操作随时可中断：导入、冲印、保存与检查更新均可取消；替换照片前会提示未保存调整。',
        '评分与设置优化：累计保存照片后支持在应用内前往应用市场评分，反馈入口移至设置页底部。'
      ],
      image: 'release_note_04_pager',
      imageRatio: 960 / 901,
      imageCaption: '按住底部指示器横滑展开扇形卡片，松手即可切换胶片、相纸或边框'
    },
    {
      id: 'v180',
      title: '41 款胶片边框实时预览与长按排序',
      bullets: [
        '边框实时预览：新增「边框」栏，可在当前照片上实时叠加预览 41 款胶片边框。',
        '单格取景调整：带画幅裁切的单开口边框支持拖动和缩放取景框，保存成片沿用预览构图。',
        '长按自定义排序：边框、胶片与相纸均支持长按拖动排序，重启后自动保留。',
        'RAW 保存提示：RAW 照片需同时选齐胶片与相纸才可保存，缺少某项时明确提示。'
      ],
      image: 'release_note_03_border',
      imageRatio: 745 / 1280,
      imageCaption: '41 款胶片边框实时叠加预览，支持自由拖动与缩放取景'
    },
    {
      id: 'v170',
      title: '自由裁切与 90° 旋转',
      bullets: [
        '照片裁切与旋转：在照片预览中打开裁切，支持自由裁切、锁定原始比例或选择常用横竖比例，并向左或向右旋转 90°。',
        '按构图保存：普通照片与冲印成片均直接保留裁切与旋转后的构图。'
      ],
      image: 'release_note_08_crop',
      imageRatio: 640 / 1299,
      imageCaption: '支持自由及常用比例裁切与左右 90° 旋转，保存沿用当前构图'
    },
    {
      id: 'v160',
      title: '修复华为竖拍 DNG 方向',
      bullets: [
        '修复部分华为手机竖拍 DNG 照片方向异常的问题，导入预览与保存到相册的成片均准确保持拍摄方向。'
      ]
    },
    {
      id: 'v150',
      title: '应用更新提醒与版本日志入口',
      bullets: [
        '检查应用更新：发现新版本时可一键前往应用商店更新；点「稍后」后七天内暂停自动提醒，仍可在设置页随时手动检查。',
        '查看版本日志：设置页新增「更新日志」入口，随时查看版本变化。'
      ]
    },
    {
      id: 'v140',
      title: '新增首页样张搭配与宽屏适配',
      bullets: [
        '新增三组首页搭配：加入海岸（Portra 160 × Supra Endura）、黑白河畔（HP5 Plus 400 × Multigrade IV RC）与林中古堡（Ektar 100 × Endura Premier），支持一键「冲印同款」。',
        '适配折叠屏与宽屏：首页按窗口宽度自适应展示 1～3 张卡片，排版更紧凑舒展。'
      ],
      image: 'release_note_01_home',
      imageRatio: 723 / 1280,
      imageCaption: '首页样张卡片展示胶卷与相纸搭配，点按「冲印同款」直接套用'
    },
    {
      id: 'v130',
      title: '统一均衡测光与胶片边框重绘',
      bullets: [
        '修复冲印亮度异常：普通图片与 RAW 统一采用均衡测光，改善明暗过渡，预览与原分辨率保存保持一致。',
        '完善胶片边框细节：重绘齿孔、边码、胶卷文字与纹理，提升横竖照片及成片的边框质感。'
      ],
      image: 'release_note_02_adjust',
      imageRatio: 766 / 1280,
      imageCaption: '统一均衡测光还原自然明暗，支持曝光、颗粒、光晕与眩光精细微调'
    },
    {
      id: 'v120',
      title: '更直观的 ±3 EV 曝光微调',
      bullets: [
        '更直观的曝光调整：向右调更亮、向左调更暗，预览与原分辨率保存同步生效。',
        '易微调范围：曝光调整范围设为 -3 ～ +3 EV，默认 0 EV，支持一键复位。'
      ]
    },
    {
      id: 'v110',
      title: '预览色彩修复与稳定性提升',
      bullets: [
        '修复预览色彩与明暗：修正部分带色彩配置及透明通道图片导入后亮度、色彩异常的问题，改善部分 RAW 原图预览偏暗的情况。',
        '提升导入稳定性：修复多次导入 RAW 或切换页面后偶发闪退，优化长时间保存耗时说明与致谢动画过渡。'
      ]
    },
    {
      id: 'v100',
      title: '全新样张首页、冲印同款与导入提速',
      bullets: [
        '全新首页与冲印同款：以横滑图文卡片展示经典胶片与相纸搭配，支持触觉反馈与一键「冲印同款」；首页样张体积从约 8.75 MB 压缩至 1.15 MB。',
        '更快导入与按需冲印：通过多线程解码与结果复用缩短 RAW 导入和保存耗时；导入先显示原图，选好材料再冲印，成片文件名自动附带胶片与相纸型号。',
        '暗房滑条与彩蛋：全新暖金色单行滑条更好区分纵向滚动与横向拖动；设置页连续点击版本号 5 次可观看致谢动画。'
      ]
    },
    {
      id: 'v030',
      title: '完善 RAW 导入与多格式输出',
      bullets: [
        '相册与文件导入：相册选图新增「全部 / RAW」筛选，导入菜单新增「从文件选择」，完善相机 RAW 原片支持。',
        '多格式输出：设置页新增 JPEG、PNG 与 HEIF 输出格式选项并自动记住选择，优化全尺寸大图保存稳定性。'
      ]
    },
    {
      id: 'v020',
      title: '原分辨率保存与设置反馈入口',
      bullets: [
        '按原始分辨率保存：普通照片与 RAW 均按原图分辨率冲印保存（0.1.0 仅保存预览尺寸），小图直接复用预览加快导出。',
        '冲印过渡与防误退：更换材料时保留上一张成片过渡；有未保存调整时退出弹出提醒。',
        '设置与反馈：新增设置页和问题反馈入口，支持附带截图与运行日志反馈。'
      ]
    },
    {
      id: 'v010',
      title: '鸿蒙胶片暗房首发上线',
      bullets: [
        '内置 25 款经典彩色负片、反转片、黑白胶卷与 9 款相纸及电影印片。',
        '支持导入照片实时冲印预览，提供曝光、颗粒、光晕、眩光调节与胶片相框保存。'
      ]
    }
  ],
  confirmLabel: '知道了',
  entryButtonLabel: '更新日志'
};

export function hasReleaseNotesContent(doc: ReleaseNotesDocument = RELEASE_NOTES_DOC): boolean {
  return doc.sections.length > 0 && doc.versions.length > 0;
}
