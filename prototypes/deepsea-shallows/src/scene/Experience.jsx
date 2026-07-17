import WaterDome from './WaterDome.jsx';
import WaterSurface from './WaterSurface.jsx';
import Seafloor from './Seafloor.jsx';
import GodRays from './GodRays.jsx';
import Particles from './Particles.jsx';
import Lighting from './Lighting.jsx';
import Effects from './Effects.jsx';
import FocusRipple from './FocusRipple.jsx';
import School from '../creatures/School.jsx';
import HeroFish from '../creatures/HeroFish.jsx';
import Silhouettes from '../creatures/Silhouettes.jsx';
import CoralGarden from '../coral/CoralGarden.jsx';
import BoundedRig from '../interaction/BoundedRig.jsx';

export default function Experience() {
  return (
    <>
      <fogExp2 attach="fog" args={[0x041733, 0.035]} />
      <BoundedRig />
      <Lighting />
      <WaterDome />
      <WaterSurface />
      <Seafloor />
      <GodRays />
      <Particles />
      <CoralGarden />
      <School />
      <HeroFish />
      <Silhouettes />
      <FocusRipple />
      <Effects />
    </>
  );
}
