// User-facing guidance for RAW decode failures the bundled decoder reports by model.
const NIKON_HE_FAILED = 'Nikon HE/HE* RAW could not be decoded';

export function rawDecodeHint(message: string): string {
  if (message.includes(NIKON_HE_FAILED)) {
    return '这张照片使用尼康高效率（HE/HE*）压缩，当前无法解码。处理现有照片：先用支持该格式的软件导出 JPEG 再导入；后续拍摄可在相机里把 RAW 压缩改为「无损压缩」或「未压缩」。';
  }
  return '';
}

// A RAW decoder reason that names a known cause must survive the fallback for
// files whose name carries no RAW suffix: such a file cannot be decoded as a
// photo, so falling back would only replace the known reason with a generic one.
export function keepsRawReason(knownRaw: boolean, rawReason: string): boolean {
  return knownRaw || rawDecodeHint(rawReason).length > 0;
}
