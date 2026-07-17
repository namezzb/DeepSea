export default function Lighting() {
  return (
    <group>
      <directionalLight
        position={[-5, 11, 3]}
        intensity={3.2}
        color={0xbfeeff}
        castShadow
        shadow-mapSize={[1024, 1024]}
        shadow-camera-left={-15}
        shadow-camera-right={15}
        shadow-camera-top={15}
        shadow-camera-bottom={-15}
      />
      <hemisphereLight args={[0x6bdcff, 0x071020, 1.8]} />
      <pointLight position={[5, -0.5, -7]} intensity={22} distance={14} decay={2} color={0xff7f5c} />
    </group>
  );
}
