import { useEffect, useMemo, useRef } from 'react';
import { useFrame, useThree } from '@react-three/fiber';
import * as THREE from 'three';
import { useExperience, DEPTH_GARDEN } from '../state/store.js';

const PRELUDE_POS = new THREE.Vector3(0, 1.6, 5.2);
const PRELUDE_LOOK = new THREE.Vector3(0.2, 10.2, 0.6);
const GARDEN_POS = new THREE.Vector3(0, 1.2, 9.6);
const GARDEN_LOOK = new THREE.Vector3(0, 0.2, -5.8);
const DESCENT_SECONDS = 4.6;

function easeInOut(t) {
  return t < 0.5 ? 2 * t * t : 1 - ((-2 * t + 2) ** 2) / 2;
}

export default function BoundedRig() {
  const camera = useThree((s) => s.camera);
  const gl = useThree((s) => s.gl);
  const phase = useExperience((s) => s.phase);
  const beginDescent = useExperience((s) => s.beginDescent);
  const arriveGarden = useExperience((s) => s.arriveGarden);
  const setDepth = useExperience((s) => s.setDepth);
  const dismissHint = useExperience((s) => s.dismissHint);

  const rig = useRef({
    yaw: 0, pitch: 0, dolly: 0,
    yawTarget: 0, pitchTarget: 0, dollyTarget: 0,
    descentT: 0,
    down: false, downX: 0, downY: 0, prevX: 0, prevY: 0, dragDy: 0,
  });

  useEffect(() => {
    const el = gl.domElement;
    const r = rig.current;

    const onPointerDown = (e) => {
      r.down = true;
      r.downX = r.prevX = e.clientX;
      r.downY = r.prevY = e.clientY;
      r.dragDy = 0;
    };
    const onPointerMove = (e) => {
      if (!r.down) return;
      const dx = e.clientX - r.prevX;
      const dy = e.clientY - r.prevY;
      r.prevX = e.clientX;
      r.prevY = e.clientY;
      r.dragDy += dy;
      const p = useExperience.getState().phase;
      if (p === 'garden') {
        r.yawTarget = THREE.MathUtils.clamp(r.yawTarget - dx * 0.0024, -0.62, 0.62);
        r.pitchTarget = THREE.MathUtils.clamp(r.pitchTarget + dy * 0.0017, -0.22, 0.2);
        dismissHint();
      } else if (p === 'prelude' && r.dragDy > 72) {
        beginDescent();
      }
    };
    const onPointerUp = () => { r.down = false; };
    const onWheel = (e) => {
      const p = useExperience.getState().phase;
      if (p === 'prelude' && e.deltaY > 4) beginDescent();
      else if (p === 'garden') {
        r.dollyTarget = THREE.MathUtils.clamp(r.dollyTarget + e.deltaY * 0.0009, 0, 1);
        dismissHint();
      }
    };
    const onKey = (e) => {
      if (e.key === 'ArrowDown' || e.key === ' ') beginDescent();
    };

    el.addEventListener('pointerdown', onPointerDown);
    window.addEventListener('pointermove', onPointerMove);
    window.addEventListener('pointerup', onPointerUp);
    el.addEventListener('wheel', onWheel, { passive: true });
    window.addEventListener('keydown', onKey);
    return () => {
      el.removeEventListener('pointerdown', onPointerDown);
      window.removeEventListener('pointermove', onPointerMove);
      window.removeEventListener('pointerup', onPointerUp);
      el.removeEventListener('wheel', onWheel);
      window.removeEventListener('keydown', onKey);
    };
  }, [gl, beginDescent, dismissHint]);

  const pos = useMemo(() => new THREE.Vector3(), []);
  const look = useMemo(() => new THREE.Vector3(), []);

  useFrame((state, delta) => {
    const r = rig.current;
    const time = state.clock.elapsedTime;
    const p = useExperience.getState().phase;

    if (p === 'prelude') {
      pos.copy(PRELUDE_POS);
      pos.x += Math.sin(time * 0.12) * 0.3;
      pos.y += Math.sin(time * 0.17) * 0.18;
      look.copy(PRELUDE_LOOK);
      look.x += Math.sin(time * 0.09) * 0.5;
      camera.position.lerp(pos, 0.04);
      camera.lookAt(look);
      r.descentT = 0;
      return;
    }

    if (p === 'descent') {
      r.descentT = Math.min(1, r.descentT + delta / DESCENT_SECONDS);
      const t = easeInOut(r.descentT);
      pos.lerpVectors(PRELUDE_POS, GARDEN_POS, t);
      pos.y += Math.sin(t * Math.PI) * 1.4;
      look.lerpVectors(PRELUDE_LOOK, GARDEN_LOOK, t);
      camera.position.copy(pos);
      camera.lookAt(look);
      setDepth(Math.round(DEPTH_GARDEN * t));
      if (r.descentT >= 1) arriveGarden();
      return;
    }

    // garden：有界环视 + 有限游移（阻尼趋近目标）
    r.yaw = THREE.MathUtils.damp(r.yaw, r.yawTarget, 4.2, delta);
    r.pitch = THREE.MathUtils.damp(r.pitch, r.pitchTarget, 4.2, delta);
    r.dolly = THREE.MathUtils.damp(r.dolly, r.dollyTarget, 3.4, delta);

    pos.copy(GARDEN_POS);
    pos.x += Math.sin(time * 0.09) * 0.34 + r.yaw * 3.0;
    pos.y += Math.sin(time * 0.13) * 0.15 - r.pitch * 2.2;
    pos.z += -r.dolly * 3.4 - Math.cos(time * 0.08) * 0.3;
    look.set(r.yaw * 3.8, GARDEN_LOOK.y - r.pitch * 3.1, GARDEN_LOOK.z);
    camera.position.copy(pos);
    camera.lookAt(look);
  });

  return null;
}
