import { useRef } from 'react';
import { Canvas, useFrame } from '@react-three/fiber';
import { OrbitControls, Stars } from '@react-three/drei';
import * as THREE from 'three';
import { ParticleNetwork } from './ParticleNetwork';
import { FragmentedGlobe } from './Globe';

// Animated core sphere
function CoreSphere() {
  const meshRef = useRef<THREE.Mesh>(null);

  useFrame(({ clock }) => {
    if (meshRef.current) {
      const scale = 1 + Math.sin(clock.getElapsedTime() * 0.5) * 0.05;
      meshRef.current.scale.set(scale, scale, scale);
    }
  });

  return (
    <mesh ref={meshRef}>
      <sphereGeometry args={[1.5, 32, 32]} />
      <meshBasicMaterial
        color="#3B82F6"
        transparent
        opacity={0.8}
      />
    </mesh>
  );
}

// Orbiting rings
function OrbitingRings() {
  const groupRef = useRef<THREE.Group>(null);

  useFrame(({ clock }) => {
    if (groupRef.current) {
      groupRef.current.rotation.x = clock.getElapsedTime() * 0.1;
      groupRef.current.rotation.y = clock.getElapsedTime() * 0.15;
    }
  });

  return (
    <group ref={groupRef}>
      {[3, 4.5, 6].map((radius, i) => (
        <mesh key={i} rotation={[Math.PI / 2, 0, 0]}>
          <ringGeometry args={[radius - 0.02, radius, 64]} />
          <meshBasicMaterial
            color={i === 0 ? '#3B82F6' : i === 1 ? '#8B5CF6' : '#10B981'}
            transparent
            opacity={0.3}
            side={THREE.DoubleSide}
          />
        </mesh>
      ))}
    </group>
  );
}

// Main Hero Scene
export function HeroScene() {
  return (
    <div className="absolute inset-0 z-0">
      <Canvas
        camera={{ position: [0, 0, 15], fov: 60 }}
        gl={{ antialias: true, alpha: true }}
      >
        <ambientLight intensity={0.5} />
        <pointLight position={[10, 10, 10]} intensity={1} />
        
        {/* Background stars */}
        <Stars
          radius={100}
          depth={50}
          count={1000}
          factor={4}
          saturation={0}
          fade
        />

        {/* Central elements */}
        <group position={[0, 0, 0]}>
          <CoreSphere />
          <OrbitingRings />
        </group>

        {/* Particle network */}
        <ParticleNetwork
          count={150}
          connectionDistance={4}
          particleSize={0.08}
          color="#3B82F6"
          speed={0.02}
        />

        {/* Fragmented globe in background */}
        <group position={[8, -3, -10]}>
          <FragmentedGlobe
            radius={3}
            fragmentCount={30}
          />
        </group>

        <OrbitControls
          enableZoom={false}
          enablePan={false}
          autoRotate
          autoRotateSpeed={0.5}
          maxPolarAngle={Math.PI / 2}
          minPolarAngle={Math.PI / 2}
        />
      </Canvas>
    </div>
  );
}

// Simplified scene for mobile
export function HeroSceneMobile() {
  return (
    <div className="absolute inset-0 z-0">
      <Canvas
        camera={{ position: [0, 0, 12], fov: 60 }}
        gl={{ antialias: false, alpha: true }}
      >
        <ambientLight intensity={0.5} />
        
        <Stars
          radius={50}
          depth={30}
          count={300}
          factor={2}
          saturation={0}
          fade
        />

        <group position={[0, 0, 0]}>
          <CoreSphere />
          <OrbitingRings />
        </group>

        <OrbitControls
          enableZoom={false}
          enablePan={false}
          autoRotate
          autoRotateSpeed={0.3}
        />
      </Canvas>
    </div>
  );
}
