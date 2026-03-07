# NeutralNet V9 电影级3D叙事需求文档

## 7.1 电影级渲染管线

### 渲染配置

```typescript
interface RenderConfig {
  // HDR渲染
  hdr: {
    enabled: true;
    exposure: 1.0;
    toneMapping: 'ACESFilmic';
  };
  
  // Bloom效果
  bloom: {
    enabled: true;
    intensity: 0.5;        // 克制强度
    threshold: 0.8;
    radius: 0.5;
  };
  
  // 景深
  depthOfField: {
    enabled: true;
    focusDistance: 10;
    focalLength: 50;
    bokehScale: 0.5;
  };
  
  // 环境遮蔽
  ssao: {
    enabled: true;
    intensity: 0.5;
    radius: 0.3;
  };
  
  // 阴影
  shadows: {
    enabled: true;
    type: 'PCFSoftShadowMap';
    mapSize: 2048;
  };
  
  // 色彩校正
  colorCorrection: {
    enabled: true;
    brightness: 0.05;
    contrast: 1.1;
    saturation: 0.9;
  };
  
  // 轻微色差
  chromaticAberration: {
    enabled: true;
    offset: 0.003;         // 非常轻微
  };
}
```

### 性能自适应

```typescript
interface PerformanceTiers {
  ultra: {
    particleCount: 50000;
    shadowQuality: 'high';
    postProcessing: 'full';
    targetFPS: 60;
  };
  high: {
    particleCount: 25000;
    shadowQuality: 'medium';
    postProcessing: 'reduced';
    targetFPS: 60;
  };
  medium: {
    particleCount: 10000;
    shadowQuality: 'low';
    postProcessing: 'minimal';
    targetFPS: 30;
  };
  low: {
    particleCount: 0;      // 禁用粒子
    shadowQuality: 'none';
    postProcessing: 'none';
    targetFPS: 30;
  };
}

// 自动检测并切换
function detectPerformanceTier(): PerformanceTier {
  const gpu = detectGPU();
  const isMobile = /Android|webOS|iPhone|iPad|iPod/i.test(navigator.userAgent);
  
  if (isMobile) return 'low';
  if (gpu.tier === 'high') return 'ultra';
  if (gpu.tier === 'medium') return 'high';
  return 'medium';
}
```

---

## 7.2 镜头语言系统

### 镜头运动类型

```typescript
type CameraMovement = 
  | 'dolly'      // 推拉
  | 'pan'        // 平移
  | 'tilt'       // 俯仰
  | 'orbit'      // 环绕
  | 'crane'      // 升降
  | 'zoom'       // 变焦
  | 'static';    // 静止

interface CameraKeyframe {
  position: Vector3;
  target: Vector3;
  fov: number;
  duration: number;
  easing: string;
}
```

### 章节切换镜头

```typescript
const chapterTransitions: Record<string, CameraTransition> = {
  'ch1-to-ch2': {
    type: 'orbit',
    from: { theta: 0, phi: Math.PI / 2, radius: 20 },
    to: { theta: Math.PI, phi: Math.PI / 3, radius: 15 },
    duration: 800,
    easing: 'cubic-bezier(0.4, 0, 0.2, 1)'
  },
  
  'ch2-to-ch3': {
    type: 'dolly',
    from: { z: 20 },
    to: { z: 5 },
    duration: 800,
    easing: 'cubic-bezier(0.4, 0, 0.2, 1)'
  },
  
  'ch3-to-ch4': {
    type: 'crane',
    from: { y: 5 },
    to: { y: 15 },
    duration: 800,
    easing: 'cubic-bezier(0.4, 0, 0.2, 1)'
  }
};
```

### Spring Physics缓动

```typescript
// 使用spring-physics而非线性插值
function springLerp(
  current: number,
  target: number,
  velocity: number,
  stiffness: number = 0.1,
  damping: number = 0.8
): { value: number; velocity: number } {
  const force = (target - current) * stiffness;
  const newVelocity = (velocity + force) * damping;
  const newValue = current + newVelocity;
  
  return { value: newValue, velocity: newVelocity };
}
```

### 呼吸感实现

```typescript
// 相机轻微浮动
function cameraBreathing(camera: Camera, time: number) {
  const breatheY = Math.sin(time * 0.5) * 0.1;
  const breatheZ = Math.cos(time * 0.3) * 0.05;
  
  camera.position.y += breatheY;
  camera.position.z += breatheZ;
}
```

---

## 7.3 章节形态重组

### 形态变换系统

```typescript
interface MorphTarget {
  chapter: string;
  geometry: BufferGeometry;
  material: Material;
  particleSystem: ParticleSystem;
}

class ChapterMorphController {
  private currentChapter: string;
  private morphProgress: number = 0;
  
  transition(from: string, to: string): void {
    // 1. 解构当前章节
    this.deconstruct(from);
    
    // 2. 聚合到中心
    this.aggregateToCenter();
    
    // 3. 重组为新章节
    this.reconstruct(to);
  }
  
  private deconstruct(chapter: string): void {
    // 元素分散动画
    const elements = this.getChapterElements(chapter);
    elements.forEach(el => {
      gsap.to(el.position, {
        x: (Math.random() - 0.5) * 10,
        y: (Math.random() - 0.5) * 10,
        z: (Math.random() - 0.5) * 10,
        duration: 0.4,
        ease: 'power2.in'
      });
      gsap.to(el.scale, {
        x: 0, y: 0, z: 0,
        duration: 0.4,
        ease: 'power2.in'
      });
    });
  }
  
  private aggregateToCenter(): void {
    // 所有元素汇聚到中心点
    gsap.to(this.scene.center, {
      scale: { x: 1, y: 1, z: 1 },
      duration: 0.2,
      ease: 'power2.out'
    });
  }
  
  private reconstruct(chapter: string): void {
    // 新章节元素从中心展开
    const newElements = this.getChapterElements(chapter);
    newElements.forEach((el, i) => {
      el.position.set(0, 0, 0);
      el.scale.set(0, 0, 0);
      
      gsap.to(el.position, {
        x: el.targetPosition.x,
        y: el.targetPosition.y,
        z: el.targetPosition.z,
        duration: 0.4,
        delay: i * 0.05,
        ease: 'power2.out'
      });
      
      gsap.to(el.scale, {
        x: 1, y: 1, z: 1,
        duration: 0.4,
        delay: i * 0.05,
        ease: 'back.out(1.7)'
      });
    });
  }
}
```

### 章节形态定义

```typescript
const chapterMorphologies: Record<string, Morphology> = {
  'ch1-fragmentation': {
    baseShape: 'sphere',
    deformation: 'fractured',
    particles: 'scattered',
    connections: 'broken'
  },
  
  'ch2-sha': {
    baseShape: 'hexagon',
    deformation: 'modular',
    particles: 'orbiting',
    connections: 'radial'
  },
  
  'ch3-relay-exit': {
    baseShape: 'layers',
    deformation: 'stacked',
    particles: 'flowing',
    connections: 'vertical'
  },
  
  'ch4-iron-dome': {
    baseShape: 'dome',
    deformation: 'shield',
    particles: 'defensive',
    connections: 'protective'
  },
  
  'ch5-handshake': {
    baseShape: 'dual-orbit',
    deformation: 'interlocking',
    particles: 'meeting',
    connections: 'bidirectional'
  },
  
  'ch6-tokenomics': {
    baseShape: 'dual-ring',
    deformation: 'intersecting',
    particles: 'circulating',
    connections: 'cyclic'
  },
  
  'ch7-risk-pool': {
    baseShape: 'pool',
    deformation: 'liquid',
    particles: 'floating',
    connections: 'surface'
  },
  
  'ch8-a2a': {
    baseShape: 'network',
    deformation: 'mesh',
    particles: 'distributed',
    connections: 'mesh'
  }
};
```

---

## 7.4 GPU粒子网络

### 粒子系统配置

```typescript
interface ParticleSystemConfig {
  count: number;
  size: number;
  color: Color;
  opacity: number;
  
  // 动态行为
  behavior: {
    type: 'float' | 'orbit' | 'flow' | 'network';
    speed: number;
    noiseScale: number;
    attractionStrength: number;
  };
  
  // 连线配置
  connections: {
    enabled: boolean;
    maxDistance: number;
    lineWidth: number;
    lineOpacity: number;
    color: Color;
  };
  
  // 脉冲效果
  pulses: {
    enabled: boolean;
    frequency: number;
    speed: number;
    color: Color;
  };
}
```

### 粒子网络实现

```typescript
class GPUParticleNetwork {
  private particles: Float32Array;
  private velocities: Float32Array;
  private connections: Uint16Array;
  
  constructor(config: ParticleSystemConfig) {
    this.initParticles(config.count);
    this.initConnections(config.connections.maxDistance);
  }
  
  private initParticles(count: number): void {
    this.particles = new Float32Array(count * 3);
    this.velocities = new Float32Array(count * 3);
    
    for (let i = 0; i < count; i++) {
      this.particles[i * 3] = (Math.random() - 0.5) * 20;
      this.particles[i * 3 + 1] = (Math.random() - 0.5) * 20;
      this.particles[i * 3 + 2] = (Math.random() - 0.5) * 20;
    }
  }
  
  private initConnections(maxDistance: number): void {
    // 使用空间哈希加速近邻搜索
    const spatialHash = new SpatialHash(this.particles, maxDistance);
    const connections: number[] = [];
    
    for (let i = 0; i < this.particles.length / 3; i++) {
      const neighbors = spatialHash.query(i, maxDistance);
      for (const j of neighbors) {
        if (i < j) {  // 避免重复
          connections.push(i, j);
        }
      }
    }
    
    this.connections = new Uint16Array(connections);
  }
  
  update(deltaTime: number): void {
    // GPU计算粒子运动
    this.computeShader.dispatch({
      particles: this.particles,
      velocities: this.velocities,
      deltaTime,
      time: performance.now() / 1000
    });
    
    // 更新连线
    this.updateConnections();
  }
  
  // 发射脉冲
  emitPulse(from: number, to: number): void {
    this.pulses.push({
      from,
      to,
      progress: 0,
      color: new Color(0x3B82F6)
    });
  }
}
```

### 脉冲传播效果

```typescript
interface Pulse {
  from: Vector3;
  to: Vector3;
  progress: number;
  speed: number;
  color: Color;
}

function renderPulse(pulse: Pulse, deltaTime: number): void {
  pulse.progress += pulse.speed * deltaTime;
  
  if (pulse.progress >= 1) {
    // 脉冲到达，触发效果
    triggerNodeGlow(pulse.to);
    return;
  }
  
  // 计算当前位置
  const currentPos = new Vector3().lerpVectors(
    pulse.from,
    pulse.to,
    pulse.progress
  );
  
  // 渲染发光球体
  renderGlowSphere(currentPos, pulse.color, 1 - pulse.progress);
}
```

---

## 7.5 经济参数影响3D形态

### Financial-to-Visual Mapping

```typescript
interface FinancialVisualMapping {
  // 质押量影响核心稳定度
  stakeNEUT: {
    parameter: 'coreStability';
    visualEffect: {
      type: 'glowIntensity';
      range: [0.2, 1.0];
      mapping: 'linear';
    };
    visualEffect2: {
      type: 'connectionStability';
      range: [0.5, 1.0];
      mapping: 'sqrt';
    };
  };
  
  // 预算影响轨道半径
  budgetNC: {
    parameter: 'orbitRadius';
    visualEffect: {
      type: 'particleOrbit';
      range: [5, 15];
      mapping: 'log';
    };
    visualEffect2: {
      type: 'flowSpeed';
      range: [0.5, 2.0];
      mapping: 'linear';
    };
  };
  
  // 风险评分影响抖动
  riskScore: {
    parameter: 'instability';
    visualEffect: {
      type: 'jitterIntensity';
      range: [0, 0.5];
      mapping: 'linear';
    };
    visualEffect2: {
      type: 'noiseScale';
      range: [0.1, 1.0];
      mapping: 'linear';
    };
    visualEffect3: {
      type: 'alertColor';
      range: ['green', 'yellow', 'red'];
      mapping: 'threshold';
    };
  };
  
  // 池健康度影响外壳完整度
  poolHealth: {
    parameter: 'shellIntegrity';
    visualEffect: {
      type: 'crackIntensity';
      range: [0, 1];
      mapping: 'inverse';
    };
    visualEffect2: {
      type: 'shellOpacity';
      range: [0.3, 0.9];
      mapping: 'linear';
    };
  };
  
  // 延迟分布影响网络湍流
  latencyProfile: {
    parameter: 'networkTurbulence';
    visualEffect: {
      type: 'flowDistortion';
      range: [0, 0.5];
      mapping: 'latencyP95';
    };
    visualEffect2: {
      type: 'pulseSpeed';
      range: [1.0, 0.3];
      mapping: 'inverse';
    };
  };
}
```

### 实时参数绑定

```typescript
class FinancialVisualBinder {
  private scene: Scene;
  private params: FinancialParams;
  
  constructor(scene: Scene) {
    this.scene = scene;
    this.bindParams();
  }
  
  bindParams(): void {
    // 监听参数变化
    watchEffect(() => {
      const stake = this.params.stakeNEUT;
      const budget = this.params.budgetNC;
      const risk = this.params.riskScore;
      const health = this.params.poolHealth;
      const latency = this.params.latencyProfile;
      
      // 更新3D形态
      this.updateCoreStability(stake);
      this.updateOrbitRadius(budget);
      this.updateInstability(risk);
      this.updateShellIntegrity(health);
      this.updateTurbulence(latency);
    });
  }
  
  private updateCoreStability(stake: number): void {
    const core = this.scene.getObjectByName('core');
    if (!core) return;
    
    // 质押越高，核心越稳定，发光越强
    const stability = Math.min(stake / 10000, 1);
    core.material.emissiveIntensity = 0.2 + stability * 0.8;
    core.material.color.lerpColors(
      new Color(0x3B82F6),
      new Color(0x8B5CF6),
      stability
    );
  }
  
  private updateInstability(risk: number): void {
    const network = this.scene.getObjectByName('network');
    if (!network) return;
    
    // 风险越高，抖动越强
    const jitter = risk / 100 * 0.5;
    network.userData.jitterIntensity = jitter;
    
    // 颜色变化
    if (risk < 30) {
      network.material.color.setHex(0x10B981);  // 绿
    } else if (risk < 70) {
      network.material.color.setHex(0xF59E0B);  // 黄
    } else {
      network.material.color.setHex(0xEF4444);  // 红
    }
  }
}
```

---

## 7.6 章节级视觉高潮

### 每章记忆点设计

```typescript
const chapterClimaxes: Record<string, VisualClimax> = {
  'ch1-fragmentation': {
    trigger: 'scroll-to-80%',
    effect: {
      type: 'shatter-reveal',
      description: '碎片地图汇聚后突然断裂显现',
      duration: 1500,
      camera: {
        movement: 'pull-back',
        from: { radius: 10 },
        to: { radius: 25 }
      }
    }
  },
  
  'ch2-sha': {
    trigger: 'click-host-node',
    effect: {
      type: 'module-expand',
      description: 'Host模块展开，桥接建立动画',
      duration: 1200,
      camera: {
        movement: 'dolly-in',
        from: { fov: 75 },
        to: { fov: 45 }
      }
    }
  },
  
  'ch3-relay-exit': {
    trigger: 'scroll-to-60%',
    effect: {
      type: 'fluid-activation',
      description: '流体网络激活，分层显示',
      duration: 2000,
      camera: {
        movement: 'crane-up',
        from: { y: 5 },
        to: { y: 20 }
      }
    }
  },
  
  'ch4-iron-dome': {
    trigger: 'auto-play-on-enter',
    effect: {
      type: 'radar-intercept',
      description: '雷达扫描+威胁拦截态势',
      duration: 3000,
      camera: {
        movement: 'orbit',
        from: { theta: 0 },
        to: { theta: Math.PI * 2 }
      }
    }
  },
  
  'ch5-handshake': {
    trigger: 'click-handshake-button',
    effect: {
      type: 'beam-lock',
      description: '双端握手光束+预算/质押锁定',
      duration: 2000,
      camera: {
        movement: 'pan-around',
        from: { phi: Math.PI / 2 },
        to: { phi: Math.PI / 3 }
      }
    }
  },
  
  'ch6-tokenomics': {
    trigger: 'scroll-to-70%',
    effect: {
      type: 'dual-orbit-merge',
      description: '双轨交汇+结算脉冲',
      duration: 2500,
      camera: {
        movement: 'zoom-in',
        from: { fov: 75 },
        to: { fov: 35 }
      }
    }
  },
  
  'ch7-risk-pool': {
    trigger: 'hover-pool',
    effect: {
      type: 'water-ripple',
      description: '水面震荡波+免赔线+赔付边界',
      duration: 2000,
      camera: {
        movement: 'tilt-down',
        from: { phi: Math.PI / 3 },
        to: { phi: Math.PI / 2.5 }
      }
    }
  },
  
  'ch8-a2a': {
    trigger: 'scroll-to-90%',
    effect: {
      type: 'network-ignite',
      description: '全网连线瞬时点亮（克制）',
      duration: 3000,
      camera: {
        movement: 'pull-back-rotate',
        from: { radius: 10, theta: 0 },
        to: { radius: 30, theta: Math.PI }
      }
    }
  }
};
```

### 高潮效果实现示例

```typescript
// Ch1: 碎片汇聚后断裂
function ch1Climax(): void {
  const fragments = scene.getObjectsByName('fragment');
  
  // 阶段1: 汇聚
  gsap.to(fragments, {
    position: { x: 0, y: 0, z: 0 },
    rotation: { x: 0, y: 0, z: 0 },
    duration: 0.8,
    ease: 'power2.inOut',
    stagger: 0.02
  });
  
  // 阶段2: 断裂
  setTimeout(() => {
    fragments.forEach((frag, i) => {
      const direction = frag.userData.originalPosition.clone().normalize();
      gsap.to(frag.position, {
        x: direction.x * 15,
        y: direction.y * 15,
        z: direction.z * 15,
        duration: 0.7,
        ease: 'power2.out',
        delay: i * 0.01
      });
    });
  }, 800);
}

// Ch8: 网络点亮
function ch8Climax(): void {
  const nodes = scene.getObjectsByName('a2a-node');
  const connections = scene.getObjectsByName('a2a-connection');
  
  // 节点依次点亮
  nodes.forEach((node, i) => {
    gsap.to(node.material, {
      emissiveIntensity: 1,
      duration: 0.3,
      delay: i * 0.01,
      ease: 'power2.out'
    });
  });
  
  // 连线随后点亮
  connections.forEach((conn, i) => {
    gsap.to(conn.material, {
      opacity: 1,
      duration: 0.2,
      delay: 0.5 + i * 0.005,
      ease: 'power2.out'
    });
  });
}
```

---

## 7.7 技术实现栈

### 核心库

```json
{
  "three": "^0.160.0",
  "@react-three/fiber": "^8.15.0",
  "@react-three/drei": "^9.92.0",
  "@react-three/postprocessing": "^2.15.0",
  "gsap": "^3.12.0",
  "leva": "^0.9.35"
}
```

### 性能优化

```typescript
// 使用InstancedMesh减少draw call
const instancedMesh = new InstancedMesh(geometry, material, count);

// LOD系统
const lod = new LOD();
lod.addLevel(highDetailMesh, 0);
lod.addLevel(mediumDetailMesh, 50);
lod.addLevel(lowDetailMesh, 100);

// 视锥剔除
const frustum = new Frustum();
frustum.setFromProjectionMatrix(camera.projectionMatrix);

// 对象池
const particlePool = new ObjectPool(Particle, 10000);
```
