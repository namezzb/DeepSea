import fs from 'node:fs';
import path from 'node:path';

const [manifestPath, featureId, ...framePaths] = process.argv.slice(2);
if (!manifestPath || !featureId || framePaths.length < 2) {
  console.error('用法：node verify-frame-motion.mjs <manifest> <feature> <before.bmp> <after-1.bmp> [after-N.bmp...]');
  process.exit(2);
}

function readBmp(path) {
  const source = fs.readFileSync(path);
  if (source.toString('ascii', 0, 2) !== 'BM') throw new Error(`${path} 不是 BMP`);
  const offset = source.readUInt32LE(10);
  const width = source.readInt32LE(18);
  const signedHeight = source.readInt32LE(22);
  const height = Math.abs(signedHeight);
  const bitsPerPixel = source.readUInt16LE(28);
  const compression = source.readUInt32LE(30);
  if (width <= 0 || height <= 0 || bitsPerPixel !== 24 || compression !== 0) {
    throw new Error(`${path} 必须是未压缩 24-bit BMP`);
  }
  const rowStride = Math.ceil((width * 3) / 4) * 4;
  const rgb = new Uint8Array(width * height * 3);
  for (let y = 0; y < height; y += 1) {
    const sourceY = signedHeight > 0 ? height - 1 - y : y;
    const rowOffset = offset + sourceY * rowStride;
    for (let x = 0; x < width; x += 1) {
      const sourceOffset = rowOffset + x * 3;
      const targetOffset = (y * width + x) * 3;
      rgb[targetOffset] = source[sourceOffset + 2];
      rgb[targetOffset + 1] = source[sourceOffset + 1];
      rgb[targetOffset + 2] = source[sourceOffset];
    }
  }
  return { width, height, rgb };
}

function luminance(image, x, y) {
  const offset = (y * image.width + x) * 3;
  return image.rgb[offset] * 0.2126 + image.rgb[offset + 1] * 0.7152 + image.rgb[offset + 2] * 0.0722;
}

function estimateShift(before, after, maxShiftPx) {
  const sampleStep = 8;
  const shiftStep = 4;
  const marginX = Math.floor(before.width * 0.06);
  const marginY = Math.floor(before.height * 0.06);
  let best = { score: Number.POSITIVE_INFINITY, x: 0, y: 0 };
  for (let shiftY = -maxShiftPx; shiftY <= maxShiftPx; shiftY += shiftStep) {
    for (let shiftX = -maxShiftPx; shiftX <= maxShiftPx; shiftX += shiftStep) {
      let difference = 0;
      let samples = 0;
      for (let y = marginY; y < before.height - marginY; y += sampleStep) {
        const afterY = y - shiftY;
        if (afterY < 0 || afterY >= after.height) continue;
        for (let x = marginX; x < before.width - marginX; x += sampleStep) {
          const afterX = x - shiftX;
          if (afterX < 0 || afterX >= after.width) continue;
          difference += Math.abs(luminance(before, x, y) - luminance(after, afterX, afterY));
          samples += 1;
        }
      }
      const score = samples > 0 ? difference / samples : Number.POSITIVE_INFINITY;
      if (score < best.score) best = { score, x: shiftX, y: shiftY };
    }
  }
  return best;
}

function auditRegion(before, after, shift, probe) {
  const [left, top, right, bottom] = probe.region;
  const x0 = Math.max(0, Math.floor(left * before.width));
  const y0 = Math.max(0, Math.floor(top * before.height));
  const x1 = Math.min(before.width, Math.ceil(right * before.width));
  const y1 = Math.min(before.height, Math.ceil(bottom * before.height));
  let difference = 0;
  let changed = 0;
  let pixels = 0;
  for (let y = y0; y < y1; y += 1) {
    const afterY = y - shift.y;
    if (afterY < 0 || afterY >= after.height) continue;
    for (let x = x0; x < x1; x += 1) {
      const afterX = x - shift.x;
      if (afterX < 0 || afterX >= after.width) continue;
      const beforeOffset = (y * before.width + x) * 3;
      const afterOffset = (afterY * after.width + afterX) * 3;
      const pixelDifference = (
        Math.abs(before.rgb[beforeOffset] - after.rgb[afterOffset]) +
        Math.abs(before.rgb[beforeOffset + 1] - after.rgb[afterOffset + 1]) +
        Math.abs(before.rgb[beforeOffset + 2] - after.rgb[afterOffset + 2])
      ) / 3;
      difference += pixelDifference;
      if (pixelDifference > probe.pixelDelta) changed += 1;
      pixels += 1;
    }
  }
  if (pixels === 0) throw new Error('背景运动探针区域在对齐后为空');
  return {
    regionPixels: pixels,
    meanAbsoluteDifference: Number((difference / pixels).toFixed(3)),
    changedRatio: Number((changed / pixels).toFixed(4))
  };
}

const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
const probe = manifest.features?.[featureId]?.runtime?.backgroundMotionProbe;
if (!probe || !Array.isArray(probe.region) || probe.region.length !== 4) {
  throw new Error(`${featureId} 缺少 runtime.backgroundMotionProbe`);
}
const before = readBmp(framePaths[0]);
const comparisons = framePaths.slice(1).map((framePath) => {
  const after = readBmp(framePath);
  if (before.width !== after.width || before.height !== after.height) {
    throw new Error('连续帧尺寸不一致');
  }
  const shift = estimateShift(before, after, probe.maxShiftPx);
  const audit = auditRegion(before, after, shift, probe);
  return {
    frame: path.basename(framePath),
    alignedShiftPx: [shift.x, shift.y],
    alignmentMae: Number(shift.score.toFixed(3)),
    ...audit,
    passed: audit.changedRatio >= probe.minChangedRatio
  };
});
const passingComparisons = comparisons.filter((comparison) => comparison.passed).length;
const requiredComparisons = probe.minPassingComparisons ?? 1;
const changedRatios = comparisons.map((comparison) => comparison.changedRatio).sort((a, b) => a - b);
const report = {
  dimensions: [before.width, before.height],
  region: probe.region,
  pixelDelta: probe.pixelDelta,
  minimumChangedRatio: probe.minChangedRatio,
  requiredComparisons,
  passingComparisons,
  maximumChangedRatio: Math.max(...changedRatios),
  medianChangedRatio: changedRatios[Math.floor(changedRatios.length / 2)],
  comparisons,
  passed: passingComparisons >= requiredComparisons
};
console.log(JSON.stringify(report, null, 2));
if (!report.passed) {
  console.error(`开放水域动态不足：${passingComparisons}/${comparisons.length} 组达到 ` +
    `${probe.minChangedRatio}，要求至少 ${requiredComparisons} 组`);
  process.exit(1);
}
