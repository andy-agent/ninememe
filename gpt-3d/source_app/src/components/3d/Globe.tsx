import { useRef, useMemo } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';

interface GlobeProps {
  radius?: number;
  color?: string;
  wireframe?: boolean;
  rotationSpeed?: number;
}

export function Globe({
  radius = 5,
  color = '#3B82F6',
  wireframe = true,
  rotationSpeed = 0.001,
}: GlobeProps) {
  const meshRef = useRef<THREE.Mesh>(null);

  const geometry = useMemo(() => {
    return new THREE.IcosahedronGeometry(radius, 2);
  }, [radius]);

  const material = useMemo(() => {
    return new THREE.MeshBasicMaterial({
      color,
      wireframe,
      transparent: true,
      opacity: 0.3,
    });
  }, [color, wireframe]);

  useFrame(() => {
    if (meshRef.current) {
      meshRef.current.rotation.y += rotationSpeed;
    }
  });

  return (
    <mesh ref={meshRef} geometry={geometry} material={material}>
    </mesh>
  );
}

// Fragmented Globe for Chapter 1
interface FragmentedGlobeProps {
  radius?: number;
  fragmentCount?: number;
}

export function FragmentedGlobe({
  radius = 5,
  fragmentCount = 50,
}: FragmentedGlobeProps) {
  const groupRef = useRef<THREE.Group>(null);

  const fragments = useMemo(() => {
    const items = [];
    for (let i = 0; i < fragmentCount; i++) {
      const phi = Math.acos(-1 + (2 * i) / fragmentCount);
      const theta = Math.sqrt(fragmentCount * Math.PI) * phi;

      const x = radius * Math.cos(theta) * Math.sin(phi);
      const y = radius * Math.sin(theta) * Math.sin(phi);
      const z = radius * Math.cos(phi);

      items.push({
        position: [x, y, z],
        rotation: [Math.random() * Math.PI, Math.random() * Math.PI, 0],
        scale: 0.3 + Math.random() * 0.4,
      });
    }
    return items;
  }, [radius, fragmentCount]);

  useFrame(({ clock }) => {
    if (groupRef.current) {
      groupRef.current.rotation.y = clock.getElapsedTime() * 0.05;
    }
  });

  return (
    <group ref={groupRef}>
      {fragments.map((frag, i) => (
        <mesh
          key={i}
          position={frag.position as [number, number, number]}
          rotation={frag.rotation as [number, number, number]}
        >
          <boxGeometry args={[frag.scale, frag.scale, frag.scale * 0.2]} />
          <meshBasicMaterial
            color="#3B82F6"
            transparent
            opacity={0.6}
          />
        </mesh>
      ))}
    </group>
  );
}
