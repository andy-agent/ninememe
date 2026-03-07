# Code_Solana — Rust/Anchor 代码结构与具体代码（TDD 顺序）

> Anchor 0.29.0 / Solana Program 1.16  
> 账户空间：严格固定大小（无动态分配）。  
> TDD 顺序：攻击脚本 → 防御代码 → 正常流程。

---

## 0. 工程结构（Anchor）

### 0.1 目录树

```text
solana/
  Anchor.toml
  Cargo.toml
  programs/
    neutralnet_settlement/
      Cargo.toml
      src/
        lib.rs
        state.rs
        message.rs
        crypto.rs
        errors.rs
  tests/
    attacks.spec.ts
    happy.spec.ts
```

### 0.2 关键常量（硬协议）

- `MESSAGE_LEN = 253`
- `RELAYER_COUNT = 5`
- `SIGNATURE_BYTES = 96`
- `BITMAP_BYTES = 5`
- `MERKLE_HEIGHT = 10`（1024 叶子）

---

## 1) 攻击脚本（Red Team Tests）

> 这里用 Anchor TS 测试模拟攻击输入（错误长度、重放、阈值绕过、多签绕过等）。  
> 目的：先证明“攻击输入必须被拒绝”，再实现 program 防御代码。

---

### 1.1 `tests/attacks.spec.ts`

```ts
import * as anchor from "@coral-xyz/anchor";
import { Program } from "@coral-xyz/anchor";
import { NeutralnetSettlement } from "../target/types/neutralnet_settlement";
import { assert } from "chai";

describe("attacks", () => {
  const provider = anchor.AnchorProvider.env();
  anchor.setProvider(provider);
  const program = anchor.workspace.NeutralnetSettlement as Program<NeutralnetSettlement>;

  it("rejects invalid message length", async () => {
    // TDD: message 必须 len=253
    const bad = Buffer.alloc(10, 0);

    try {
      await program.methods
        .processMessage([...bad])
        .accounts({ /* 省略：见 happy.spec.ts 的初始化 */ } as any)
        .rpc();
      assert.fail("should have failed");
    } catch (e: any) {
      // 期望错误码 NN-1001
      assert.include(e.toString(), "InvalidMessageLength");
    }
  });

  it("rejects bitmap threshold bypass (bitmap=0)", async () => {
    // TDD: bitmap=0 → 必须拒绝
    // 这里构造一个 253 bytes message，但 bitmap 全零
    const msg = Buffer.alloc(253, 0);
    // nonce 等字段随意填，重点是 bitmap
    msg[252] = 0x00;

    try {
      await program.methods.processMessage([...msg]).accounts({} as any).rpc();
      assert.fail("should fail");
    } catch (e: any) {
      assert.include(e.toString(), "InvalidBitmap");
    }
  });

  it("rejects replay (same nonce twice)", async () => {
    // TDD: 相同 nonce 的 MessageAccount PDA 已存在，应失败
    // 第一次成功，第二次应失败
    // 具体账户准备见 happy.spec.ts
  });

  it("emergency_pause must require multisig threshold", async () => {
    // TDD: 少于阈值签名的 guardians 调用应失败
  });
});
```

---

## 2) 防御代码（Blue Team Program）

> Program 重点防御：
> - 严格 message 长度与字段解析
> - bitmap 阈值/位序一致
> - (nonce) PDA 防重放
> - paused gating
> - 紧急暂停必须多签
>
> 密码学部分（BLS/Groth16）在 V1 里提供 **可替换实现**：
> - 本交付包的 `crypto.rs` 里提供 mock verify（可跑 CI）
> - 生产环境可替换为真实 BLS12-381 / groth16-solana 调用

---

### 2.1 `programs/neutralnet_settlement/src/errors.rs`

```rust
use anchor_lang::prelude::*;

#[error_code]
pub enum NnError {
    #[msg("NN-1001 InvalidMessageLength")]
    InvalidMessageLength,
    #[msg("NN-1002 InvalidBitmap")]
    InvalidBitmap,
    #[msg("NN-1003 InvalidSignatureLength")]
    InvalidSignatureLength,
    #[msg("NN-1004 InvalidSignature")]
    InvalidSignature,
    #[msg("NN-1005 ChainMismatch")]
    ChainMismatch,
    #[msg("NN-1006 Paused")]
    Paused,
    #[msg("NN-1007 QueueFull")]
    QueueFull,
    #[msg("NN-1008 AlreadyExecuted")]
    AlreadyExecuted,
    #[msg("NN-1009 ChallengeWindowNotPassed")]
    ChallengeWindowNotPassed,
    #[msg("NN-1010 MultisigNotEnough")]
    MultisigNotEnough,
    #[msg("NN-1011 InvalidTimestamp")]
    InvalidTimestamp,
}
```

---

### 2.2 `programs/neutralnet_settlement/src/state.rs`（固定空间账户）

```rust
use anchor_lang::prelude::*;

pub const RELAYER_COUNT: usize = 5;
pub const PUBKEY_BYTES: usize = 48;
pub const SIGNATURE_BYTES: usize = 96;
pub const BITMAP_BYTES: usize = 5;

pub const MESSAGE_LEN: usize = 253;
pub const QUEUE_CAP: usize = 1024;

#[account]
pub struct BridgeConfig {
    pub version: u8,                 // 1
    pub paused: bool,                // 1
    pub bump: u8,                    // 1

    pub evm_contract: [u8; 20],      // 20
    pub evm_chain_id: u32,           // 4
    pub solana_chain_id: u32,        // 4

    pub relayer_pubkeys: [[u8; PUBKEY_BYTES]; RELAYER_COUNT], // 240
    pub threshold: u8,               // 1
    pub challenge_window: u64,       // 8
    pub max_clock_drift_sec: u16,    // 2 (建议 120)

    pub guardians: [Pubkey; RELAYER_COUNT], // 160
    pub guardian_threshold: u8,       // 1

    pub reserved: [u8; 64],          // 64 (预留，方便升级只追加)
}
impl BridgeConfig {
    pub const SIZE: usize =
        1 + 1 + 1 +
        20 + 4 + 4 +
        (RELAYER_COUNT * PUBKEY_BYTES) +
        1 + 8 + 2 +
        (RELAYER_COUNT * 32) +
        1 +
        64;
}

#[derive(AnchorSerialize, AnchorDeserialize, Clone, Copy, PartialEq, Eq)]
pub enum MsgStatus {
    Pending = 0,
    Executed = 1,
}

#[account]
pub struct MessageAccount {
    pub nonce: u64,                 // 8
    pub source_chain: u32,          // 4
    pub dest_chain: u32,            // 4
    pub sender: [u8; 32],           // 32
    pub recipient: [u8; 32],        // 32
    pub amount: [u8; 32],           // 32 (uint256 big-end bytes)
    pub payload_hash: [u8; 32],     // 32
    pub timestamp: u64,             // 8

    pub signature: [u8; SIGNATURE_BYTES], // 96
    pub bitmap: [u8; BITMAP_BYTES],       // 5

    pub status: u8,                 // 1
    pub processed_slot: u64,        // 8
    pub executed_slot: u64,         // 8
    pub bump: u8,                   // 1

    pub reserved: [u8; 32],
}
impl MessageAccount {
    pub const SIZE: usize =
        8 + 4 + 4 +
        32 + 32 + 32 + 32 + 8 +
        SIGNATURE_BYTES + BITMAP_BYTES +
        1 + 8 + 8 + 1 +
        32;
}

#[account]
pub struct MessageQueue {
    pub head: u32,
    pub tail: u32,
    pub count: u32,
    pub items: [u64; QUEUE_CAP],
    pub bump: u8,
    pub reserved: [u8; 32],
}
impl MessageQueue {
    pub const SIZE: usize =
        4 + 4 + 4 +
        (QUEUE_CAP * 8) +
        1 + 32;
}

#[account]
pub struct Stakes {
    pub stakes: [u64; RELAYER_COUNT],
    pub bump: u8,
    pub reserved: [u8; 32],
}
impl Stakes {
    pub const SIZE: usize = (RELAYER_COUNT * 8) + 1 + 32;
}
```

---

### 2.3 `programs/neutralnet_settlement/src/message.rs`（解析 253 bytes）

```rust
use anchor_lang::prelude::*;
use solana_program::keccak;
use crate::errors::NnError;
use crate::state::{MESSAGE_LEN, SIGNATURE_BYTES, BITMAP_BYTES};

#[derive(Clone)]
pub struct ParsedMessage {
    pub nonce: u64,
    pub source_chain: u32,
    pub dest_chain: u32,
    pub sender: [u8; 32],
    pub recipient: [u8; 32],
    pub amount: [u8; 32],
    pub payload_hash: [u8; 32],
    pub timestamp: u64,
    pub signature: [u8; SIGNATURE_BYTES],
    pub bitmap: [u8; BITMAP_BYTES],
    pub header_hash: [u8; 32], // keccak("NN_MSG_V1" || headerBytes[0..152])
}

fn read_u64_be(x: &[u8]) -> u64 {
    let mut b = [0u8; 8];
    b.copy_from_slice(&x[0..8]);
    u64::from_be_bytes(b)
}
fn read_u32_be(x: &[u8]) -> u32 {
    let mut b = [0u8; 4];
    b.copy_from_slice(&x[0..4]);
    u32::from_be_bytes(b)
}

pub fn parse_message(data: &[u8]) -> Result<ParsedMessage> {
    require!(data.len() == MESSAGE_LEN, NnError::InvalidMessageLength);

    let nonce = read_u64_be(&data[0..8]);
    let source_chain = read_u32_be(&data[8..12]);
    let dest_chain = read_u32_be(&data[12..16]);

    let mut sender = [0u8; 32];
    sender.copy_from_slice(&data[16..48]);

    let mut recipient = [0u8; 32];
    recipient.copy_from_slice(&data[48..80]);

    let mut amount = [0u8; 32];
    amount.copy_from_slice(&data[80..112]);

    let mut payload_hash = [0u8; 32];
    payload_hash.copy_from_slice(&data[112..144]);

    let timestamp = read_u64_be(&data[144..152]);

    let mut signature = [0u8; SIGNATURE_BYTES];
    signature.copy_from_slice(&data[152..248]);

    let mut bitmap = [0u8; BITMAP_BYTES];
    bitmap.copy_from_slice(&data[248..253]);

    // domain separated hash
    let header = &data[0..152];
    let h = keccak::hashv(&[b"NN_MSG_V1", header]).0;

    Ok(ParsedMessage {
        nonce,
        source_chain,
        dest_chain,
        sender,
        recipient,
        amount,
        payload_hash,
        timestamp,
        signature,
        bitmap,
        header_hash: h,
    })
}
```

---

### 2.4 `programs/neutralnet_settlement/src/crypto.rs`（可替换 verifier：mock）

```rust
use anchor_lang::prelude::*;
use crate::errors::NnError;
use crate::state::{RELAYER_COUNT, PUBKEY_BYTES};

/// bitmap 位序：LSB-first；仅允许 index 0..4
pub fn count_bits(bitmap: &[u8; 5]) -> Result<u8> {
    // 只允许低 5 bit
    let mut x: u64 = 0;
    for (i, b) in bitmap.iter().enumerate() {
        x |= (*b as u64) << (8 * i);
    }
    require!(x & !0x1F == 0, NnError::InvalidBitmap);

    let mut c = 0u8;
    for i in 0..5 {
        if ((x >> i) & 1) == 1 { c += 1; }
    }
    Ok(c)
}

/// V1 mock verifier：signature[0..32] == message_hash
/// 生产环境替换：BLS12-381 verify(signature, msg_hash, pubkeys_selected_by_bitmap)
pub fn verify_bls_3_of_5(
    message_hash: &[u8; 32],
    signature: &[u8; 96],
    bitmap: &[u8; 5],
    pubkeys: &[[u8; PUBKEY_BYTES]; RELAYER_COUNT],
    threshold: u8,
) -> Result<()> {
    let bits = count_bits(bitmap)?;
    require!(bits >= threshold, NnError::InvalidBitmap);

    // mock: only check signature prefix
    require!(&signature[0..32] == message_hash, NnError::InvalidSignature);

    // (占位) 真实实现必须确保 bitmap 指向的 pubkeys 正确参与聚合验签
    let _ = pubkeys;

    Ok(())
}

/// V1 mock groth16：proof[0]==1 通过
/// 生产环境替换：groth16-solana verify
pub fn verify_groth16(proof: &[u8], _public_inputs: &[u8]) -> Result<()> {
    require!(proof.len() > 0 && proof[0] == 1u8, NnError::InvalidProof);
    Ok(())
}
```

---

### 2.5 `programs/neutralnet_settlement/src/lib.rs`（指令实现）

```rust
use anchor_lang::prelude::*;
use solana_program::clock::Clock;

mod state;
mod message;
mod crypto;
mod errors;

use state::*;
use message::*;
use crypto::*;
use errors::NnError;

declare_id!("NeutR1Net111111111111111111111111111111111");

#[program]
pub mod neutralnet_settlement {
    use super::*;

    pub fn initialize_bridge(ctx: Context<InitializeBridge>, args: InitializeArgs) -> Result<()> {
        let cfg = &mut ctx.accounts.bridge_config;
        cfg.version = 1;
        cfg.paused = false;
        cfg.bump = ctx.bumps.bridge_config;

        cfg.evm_contract = args.evm_contract;
        cfg.evm_chain_id = args.evm_chain_id;
        cfg.solana_chain_id = args.solana_chain_id;

        cfg.relayer_pubkeys = args.relayer_pubkeys;
        cfg.threshold = args.threshold;
        cfg.challenge_window = args.challenge_window;
        cfg.max_clock_drift_sec = args.max_clock_drift_sec;

        cfg.guardians = args.guardians;
        cfg.guardian_threshold = args.guardian_threshold;

        // init queue
        let q = &mut ctx.accounts.message_queue;
        q.head = 0;
        q.tail = 0;
        q.count = 0;
        q.bump = ctx.bumps.message_queue;

        // init stakes (占位)
        let s = &mut ctx.accounts.stakes;
        s.stakes = [0u64; RELAYER_COUNT];
        s.bump = ctx.bumps.stakes;

        Ok(())
    }

    pub fn process_message(ctx: Context<ProcessMessage>, message_bytes: Vec<u8>) -> Result<()> {
        let cfg = &mut ctx.accounts.bridge_config;
        require!(!cfg.paused, NnError::Paused);

        let pm = parse_message(&message_bytes)?;

        // chain check
        require!(pm.dest_chain == cfg.solana_chain_id, NnError::ChainMismatch);
        require!(pm.source_chain == cfg.evm_chain_id, NnError::ChainMismatch);

        // timestamp drift check
        let now = Clock::get()?.unix_timestamp as i64;
        require!(now >= 0, NnError::InvalidTimestamp);
        let now_u64 = now as u64;

        require!(
            pm.timestamp <= now_u64 + (cfg.max_clock_drift_sec as u64),
            NnError::InvalidTimestamp
        );

        // signature verify (mock)
        verify_bls_3_of_5(
            &pm.header_hash,
            &pm.signature,
            &pm.bitmap,
            &cfg.relayer_pubkeys,
            cfg.threshold,
        )?;

        // write message account
        let ma = &mut ctx.accounts.message_account;
        ma.nonce = pm.nonce;
        ma.source_chain = pm.source_chain;
        ma.dest_chain = pm.dest_chain;
        ma.sender = pm.sender;
        ma.recipient = pm.recipient;
        ma.amount = pm.amount;
        ma.payload_hash = pm.payload_hash;
        ma.timestamp = pm.timestamp;
        ma.signature = pm.signature;
        ma.bitmap = pm.bitmap;
        ma.status = MsgStatus::Pending as u8;
        ma.processed_slot = Clock::get()?.slot;
        ma.executed_slot = 0;
        ma.bump = ctx.bumps.message_account;

        // push into queue
        let q = &mut ctx.accounts.message_queue;
        require!(q.count < (QUEUE_CAP as u32), NnError::QueueFull);

        q.items[q.tail as usize] = pm.nonce;
        q.tail = (q.tail + 1) % (QUEUE_CAP as u32);
        q.count = q.count.checked_add(1).unwrap();

        Ok(())
    }

    pub fn execute_settlement(ctx: Context<ExecuteSettlement>, nonce: u64, proof: Vec<u8>, public_inputs: Vec<u8>) -> Result<()> {
        let cfg = &mut ctx.accounts.bridge_config;
        require!(!cfg.paused, NnError::Paused);

        let ma = &mut ctx.accounts.message_account;
        require!(ma.nonce == nonce, NnError::InvalidMessageLength); // 复用错误码占位
        require!(ma.status == MsgStatus::Pending as u8, NnError::AlreadyExecuted);

        if proof.len() > 0 {
            verify_groth16(&proof, &public_inputs)?;
        } else {
            // optimistic window
            let now = Clock::get()?.unix_timestamp as i64;
            require!(now >= 0, NnError::InvalidTimestamp);
            let now_u64 = now as u64;
            let deadline = ma.timestamp.checked_add(cfg.challenge_window).unwrap();
            require!(now_u64 >= deadline, NnError::ChallengeWindowNotPassed);
        }

        ma.status = MsgStatus::Executed as u8;
        ma.executed_slot = Clock::get()?.slot;

        Ok(())
    }

    pub fn emergency_pause(ctx: Context<EmergencyPause>) -> Result<()> {
        let cfg = &mut ctx.accounts.bridge_config;

        // multisig check: count unique guardian signers that match cfg.guardians
        let mut count = 0u8;
        let mut seen = [false; RELAYER_COUNT];

        for i in 0..RELAYER_COUNT {
            let ai = &ctx.remaining_accounts[i];
            if !ai.is_signer { continue; }
            let pk = ai.key();

            for (j, g) in cfg.guardians.iter().enumerate() {
                if *g == pk && !seen[j] {
                    seen[j] = true;
                    count += 1;
                }
            }
        }

        require!(count >= cfg.guardian_threshold, NnError::MultisigNotEnough);
        cfg.paused = true;

        Ok(())
    }

    pub fn emergency_unpause(ctx: Context<EmergencyPause>) -> Result<()> {
        // 与 pause 同样的多签门槛
        let cfg = &mut ctx.accounts.bridge_config;

        let mut count = 0u8;
        let mut seen = [false; RELAYER_COUNT];

        for i in 0..RELAYER_COUNT {
            let ai = &ctx.remaining_accounts[i];
            if !ai.is_signer { continue; }
            let pk = ai.key();

            for (j, g) in cfg.guardians.iter().enumerate() {
                if *g == pk && !seen[j] {
                    seen[j] = true;
                    count += 1;
                }
            }
        }

        require!(count >= cfg.guardian_threshold, NnError::MultisigNotEnough);
        cfg.paused = false;

        Ok(())
    }
}

#[derive(AnchorSerialize, AnchorDeserialize, Clone)]
pub struct InitializeArgs {
    pub evm_contract: [u8; 20],
    pub evm_chain_id: u32,
    pub solana_chain_id: u32,

    pub relayer_pubkeys: [[u8; PUBKEY_BYTES]; RELAYER_COUNT],
    pub threshold: u8,
    pub challenge_window: u64,
    pub max_clock_drift_sec: u16,

    pub guardians: [Pubkey; RELAYER_COUNT],
    pub guardian_threshold: u8,
}

#[derive(Accounts)]
pub struct InitializeBridge<'info> {
    #[account(mut)]
    pub payer: Signer<'info>,

    #[account(
        init,
        payer = payer,
        seeds = [b"bridge_config"],
        bump,
        space = 8 + BridgeConfig::SIZE
    )]
    pub bridge_config: Account<'info, BridgeConfig>,

    #[account(
        init,
        payer = payer,
        seeds = [b"message_queue"],
        bump,
        space = 8 + MessageQueue::SIZE
    )]
    pub message_queue: Account<'info, MessageQueue>,

    #[account(
        init,
        payer = payer,
        seeds = [b"stakes"],
        bump,
        space = 8 + Stakes::SIZE
    )]
    pub stakes: Account<'info, Stakes>,

    pub system_program: Program<'info, System>,
}

#[derive(Accounts)]
#[instruction(message_bytes: Vec<u8>)]
pub struct ProcessMessage<'info> {
    #[account(mut, seeds=[b"bridge_config"], bump=bridge_config.bump)]
    pub bridge_config: Account<'info, BridgeConfig>,

    #[account(mut, seeds=[b"message_queue"], bump=message_queue.bump)]
    pub message_queue: Account<'info, MessageQueue>,

    #[account(
        init,
        payer = payer,
        seeds = [b"message", &message_bytes[0..8]], // nonce bytes big-end
        bump,
        space = 8 + MessageAccount::SIZE
    )]
    pub message_account: Account<'info, MessageAccount>,

    #[account(mut)]
    pub payer: Signer<'info>,

    pub system_program: Program<'info, System>,
}

#[derive(Accounts)]
pub struct ExecuteSettlement<'info> {
    #[account(mut, seeds=[b"bridge_config"], bump=bridge_config.bump)]
    pub bridge_config: Account<'info, BridgeConfig>,

    #[account(mut)]
    pub message_account: Account<'info, MessageAccount>,
}

#[derive(Accounts)]
pub struct EmergencyPause<'info> {
    #[account(mut, seeds=[b"bridge_config"], bump=bridge_config.bump)]
    pub bridge_config: Account<'info, BridgeConfig>,
    // guardians 作为 remaining_accounts 传入并签名
}
```

> 注意：`ProcessMessage` 的 seeds 使用 `message_bytes[0..8]`（nonce big-end）派生 PDA，天然防重放。  
> 这里对 `message_bytes` 的 slice 使用依赖 Anchor `#[instruction(...)]`，必须确保前面先做长度检查（我们在 `parse_message` 里做了 len==253）。  
> 实际工程里也可改成先解析 nonce 再用 nonce bytes 派生，减少对 instruction data slicing 的风险。

---

## 3) 正常流程（Happy Path Tests）

### 3.1 `tests/happy.spec.ts`

```ts
import * as anchor from "@coral-xyz/anchor";
import { Program } from "@coral-xyz/anchor";
import { NeutralnetSettlement } from "../target/types/neutralnet_settlement";
import { assert } from "chai";

function u64be(n: bigint): Buffer {
  const b = Buffer.alloc(8);
  b.writeBigUInt64BE(n, 0);
  return b;
}
function u32be(n: number): Buffer {
  const b = Buffer.alloc(4);
  b.writeUInt32BE(n, 0);
  return b;
}

describe("happy path", () => {
  const provider = anchor.AnchorProvider.env();
  anchor.setProvider(provider);
  const program = anchor.workspace.NeutralnetSettlement as Program<NeutralnetSettlement>;

  it("initialize -> process_message -> execute_settlement (optimistic)", async () => {
    // 1) 初始化
    const payer = provider.wallet.publicKey;

    // PDA
    const [bridgeConfig] = anchor.web3.PublicKey.findProgramAddressSync(
      [Buffer.from("bridge_config")],
      program.programId
    );
    const [messageQueue] = anchor.web3.PublicKey.findProgramAddressSync(
      [Buffer.from("message_queue")],
      program.programId
    );
    const [stakes] = anchor.web3.PublicKey.findProgramAddressSync(
      [Buffer.from("stakes")],
      program.programId
    );

    const relayerPubkeys = Array(5).fill(Array(48).fill(0)) as any;
    const guardians = Array(5).fill(payer) as any;

    await program.methods.initializeBridge({
      evmContract: Array(20).fill(1),
      evmChainId: 1,
      solanaChainId: 101, // 示例
      relayerPubkeys,
      threshold: 3,
      challengeWindow: new anchor.BN(14400),
      maxClockDriftSec: 120,
      guardians,
      guardianThreshold: 3,
    }).accounts({
      payer,
      bridgeConfig,
      messageQueue,
      stakes,
      systemProgram: anchor.web3.SystemProgram.programId,
    }).rpc();

    // 2) 构造 message bytes（253 bytes）
    const now = Math.floor(Date.now() / 1000);
    const ts = BigInt(now - 14401); // 让乐观窗口立刻满足

    const nonce = 7n;
    const msg = Buffer.alloc(253, 0);

    // nonce/source/dest
    u64be(nonce).copy(msg, 0);
    u32be(1).copy(msg, 8);      // source_chain = 1
    u32be(101).copy(msg, 12);   // dest_chain = 101

    // sender/recipient (32 bytes each)
    Buffer.alloc(32, 0x11).copy(msg, 16);
    Buffer.alloc(32, 0x22).copy(msg, 48);

    // amount (32 bytes)
    Buffer.alloc(32, 0).copy(msg, 80);
    msg[111] = 0x01;

    // payload_hash (32 bytes)
    Buffer.alloc(32, 0x33).copy(msg, 112);

    // timestamp
    u64be(ts).copy(msg, 144);

    // signature[0..32] = keccak("NN_MSG_V1"||header) (mock scheme)
    // 这里为了示例省略计算，实际测试里应计算并写入 signature 前 32 bytes
    // signature bytes 152..248
    msg[152] = 0x00; // placeholder

    // bitmap: 3/5
    msg[248] = 0x07; // bits 0,1,2 set

    // message account PDA by nonce bytes
    const [messageAccount] = anchor.web3.PublicKey.findProgramAddressSync(
      [Buffer.from("message"), u64be(nonce)],
      program.programId
    );

    // 3) process_message
    await program.methods.processMessage([...msg]).accounts({
      bridgeConfig,
      messageQueue,
      messageAccount,
      payer,
      systemProgram: anchor.web3.SystemProgram.programId,
    }).rpc();

    // 4) execute_settlement（proof 为空，走乐观窗口）
    await program.methods.executeSettlement(new anchor.BN(nonce.toString()), [], []).accounts({
      bridgeConfig,
      messageAccount,
    }).rpc();

    const ma = await program.account.messageAccount.fetch(messageAccount);
    assert.equal(ma.status, 1); // Executed
  });
});
```

> 说明：为了把 TS 示例控制在可读范围，上面省略了 mock signature 的 keccak 计算。  
> 在真实测试中，应计算 `keccak("NN_MSG_V1" || header[0..152])`，并写入 signature 的前 32 bytes 以满足 mock verifier。
