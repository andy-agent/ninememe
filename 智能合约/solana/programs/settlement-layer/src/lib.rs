use anchor_lang::prelude::*;
use std::cmp::max;

declare_id!("CrsGovM1s9n9VmJQhB2aF9vQ8aUQJH1w2r7v4tM3xYk6o9");

const MESSAGE_LEN: usize = 253;
const RELAYER_COUNT: usize = 5;
const MAX_QUEUE: usize = 64;

const STATUS_EMPTY: u8 = 0;
const STATUS_QUEUED: u8 = 1;
const STATUS_SETTLED: u8 = 2;

#[program]
pub mod settlement_layer {
    use super::*;

    pub fn initialize_bridge(ctx: Context<InitializeBridge>, args: InitializeBridgeArgs) -> Result<()> {
        require!(args.threshold >= 3 && args.threshold <= RELAYER_COUNT as u8, BridgeError::InvalidThreshold);

        let bridge = &mut ctx.accounts.bridge_config;
        bridge.bump = ctx.bumps.bridge_config;
        bridge.paused = false;
        bridge.local_chain_id = args.local_chain_id;
        bridge.evm_contract = args.evm_contract;
        bridge.validator_set_hash = args.validator_set_hash;
        bridge.challenge_window = args.challenge_window;
        bridge.forced_inclusion_delay = args.forced_inclusion_delay;
        bridge.min_finality_slots = args.min_finality_slots;
        bridge.guardians = args.guardians;
        bridge.threshold = args.threshold;
        bridge.last_settled_nonce = 0;

        let mut domain_data = [0u8; 24];
        domain_data[..20].copy_from_slice(&args.evm_contract);
        domain_data[20..24].copy_from_slice(&args.local_chain_id.to_be_bytes());
        bridge.domain_separator = *blake3::hash(&domain_data).as_bytes();

        let queue = &mut ctx.accounts.message_queue;
        queue.bump = ctx.bumps.message_queue;
        queue.head = 0;
        queue.tail = 0;
        queue.len = 0;
        queue.slots = [MessageSlot::default(); MAX_QUEUE];

        let stakes = &mut ctx.accounts.stakes;
        stakes.bump = ctx.bumps.stakes;
        stakes.entries = [StakeEntry::default(); RELAYER_COUNT];

        emit!(BridgeInitialized {
            local_chain_id: args.local_chain_id,
            threshold: args.threshold,
            challenge_window: args.challenge_window,
            forced_inclusion_delay: args.forced_inclusion_delay,
        });

        Ok(())
    }

    pub fn process_message(ctx: Context<ProcessMessage>, args: ProcessMessageArgs) -> Result<()> {
        let bridge = &mut ctx.accounts.bridge_config;
        let queue = &mut ctx.accounts.message_queue;

        require!(!bridge.paused, BridgeError::BridgePaused);
        require!(args.current_slot >= args.observed_finalized_slot.saturating_add(bridge.min_finality_slots), BridgeError::FinalityNotMet);

        let nonce = read_u64_be(&args.message, 0);
        let dest_chain = read_u32_be(&args.message, 12);
        let recipient = read_32(&args.message, 48);
        let amount = read_32(&args.message, 80);
        let payload_hash = read_32(&args.message, 112);
        let timestamp = read_u64_be(&args.message, 144);
        let bitmap = read_5(&args.message, 248);

        require!(dest_chain == bridge.local_chain_id, BridgeError::InvalidDestinationChain);
        require!(nonce > bridge.last_settled_nonce, BridgeError::NonceReused);
        require!(!queue.contains_nonce(nonce), BridgeError::NonceReused);

        let signer_count = bit_count(bitmap);
        require!(signer_count >= bridge.threshold, BridgeError::InsufficientSignatures);

        let digest = *blake3::hash(&args.message).as_bytes();

        queue.enqueue(MessageSlot {
            nonce,
            digest,
            recipient,
            amount,
            payload_hash,
            timestamp: timestamp as i64,
            status: STATUS_QUEUED,
        })?;

        emit!(MessageQueued {
            nonce,
            digest,
            signer_count,
            bitmap,
        });

        Ok(())
    }

    pub fn execute_settlement(ctx: Context<ExecuteSettlement>, args: ExecuteSettlementArgs) -> Result<()> {
        let bridge = &mut ctx.accounts.bridge_config;
        let queue = &mut ctx.accounts.message_queue;

        require!(!bridge.paused, BridgeError::BridgePaused);

        let clock = Clock::get()?;
        let slot_index = queue.find_nonce(args.nonce).ok_or(BridgeError::MessageNotFound)?;
        let mut slot = queue.slots[slot_index as usize];
        require!(slot.status == STATUS_QUEUED, BridgeError::InvalidMessageStatus);

        if args.use_zk {
            verify_groth16_proof_stub(args.proof, slot.digest, bridge.validator_set_hash)?;
        } else {
            let elapsed = clock.unix_timestamp.saturating_sub(slot.timestamp);
            require!(elapsed >= bridge.challenge_window as i64, BridgeError::ChallengeWindowNotElapsed);
        }

        slot.status = STATUS_SETTLED;
        queue.slots[slot_index as usize] = slot;
        bridge.last_settled_nonce = max(bridge.last_settled_nonce, args.nonce);

        emit!(SettlementExecuted {
            nonce: args.nonce,
            settled_at: clock.unix_timestamp,
            used_zk: args.use_zk,
        });

        Ok(())
    }

    pub fn emergency_pause(ctx: Context<EmergencyPause>, pause: bool) -> Result<()> {
        let bridge = &mut ctx.accounts.bridge_config;
        let signer_count = count_guardian_signers(bridge, &ctx.accounts.guardian, &ctx.remaining_accounts)?;
        require!(signer_count >= 3, BridgeError::GuardianThresholdNotMet);

        bridge.paused = pause;
        emit!(EmergencyPauseUpdated {
            paused: pause,
            signer_count,
        });

        Ok(())
    }
}

#[derive(Accounts)]
pub struct InitializeBridge<'info> {
    #[account(mut)]
    pub payer: Signer<'info>,
    #[account(
        init,
        payer = payer,
        space = BridgeConfig::SPACE,
        seeds = [b"bridge-config"],
        bump
    )]
    pub bridge_config: Account<'info, BridgeConfig>,
    #[account(
        init,
        payer = payer,
        space = MessageQueue::SPACE,
        seeds = [b"message-queue"],
        bump
    )]
    pub message_queue: Account<'info, MessageQueue>,
    #[account(
        init,
        payer = payer,
        space = Stakes::SPACE,
        seeds = [b"stakes"],
        bump
    )]
    pub stakes: Account<'info, Stakes>,
    pub system_program: Program<'info, System>,
}

#[derive(Accounts)]
pub struct ProcessMessage<'info> {
    #[account(mut, seeds = [b"bridge-config"], bump = bridge_config.bump)]
    pub bridge_config: Account<'info, BridgeConfig>,
    #[account(mut, seeds = [b"message-queue"], bump = message_queue.bump)]
    pub message_queue: Account<'info, MessageQueue>,
}

#[derive(Accounts)]
pub struct ExecuteSettlement<'info> {
    #[account(mut, seeds = [b"bridge-config"], bump = bridge_config.bump)]
    pub bridge_config: Account<'info, BridgeConfig>,
    #[account(mut, seeds = [b"message-queue"], bump = message_queue.bump)]
    pub message_queue: Account<'info, MessageQueue>,
}

#[derive(Accounts)]
pub struct EmergencyPause<'info> {
    pub guardian: Signer<'info>,
    #[account(mut, seeds = [b"bridge-config"], bump = bridge_config.bump)]
    pub bridge_config: Account<'info, BridgeConfig>,
}

#[derive(AnchorSerialize, AnchorDeserialize, Clone)]
pub struct InitializeBridgeArgs {
    pub evm_contract: [u8; 20],
    pub local_chain_id: u32,
    pub validator_set_hash: [u8; 32],
    pub challenge_window: u64,
    pub forced_inclusion_delay: u64,
    pub min_finality_slots: u64,
    pub guardians: [Pubkey; RELAYER_COUNT],
    pub threshold: u8,
}

#[derive(AnchorSerialize, AnchorDeserialize, Clone)]
pub struct ProcessMessageArgs {
    pub message: [u8; MESSAGE_LEN],
    pub observed_finalized_slot: u64,
    pub current_slot: u64,
}

#[derive(AnchorSerialize, AnchorDeserialize, Clone)]
pub struct ExecuteSettlementArgs {
    pub nonce: u64,
    pub proof: [u8; 32],
    pub use_zk: bool,
}

#[account]
pub struct BridgeConfig {
    pub bump: u8,
    pub paused: bool,
    pub local_chain_id: u32,
    pub evm_contract: [u8; 20],
    pub validator_set_hash: [u8; 32],
    pub challenge_window: u64,
    pub forced_inclusion_delay: u64,
    pub min_finality_slots: u64,
    pub threshold: u8,
    pub guardians: [Pubkey; RELAYER_COUNT],
    pub domain_separator: [u8; 32],
    pub last_settled_nonce: u64,
}

impl BridgeConfig {
    pub const SPACE: usize = 8 + 1 + 1 + 4 + 20 + 32 + 8 + 8 + 8 + 1 + (32 * RELAYER_COUNT) + 32 + 8;
}

#[account]
pub struct MessageQueue {
    pub bump: u8,
    pub head: u16,
    pub tail: u16,
    pub len: u16,
    pub slots: [MessageSlot; MAX_QUEUE],
}

impl MessageQueue {
    pub const SPACE: usize = 8 + 1 + 2 + 2 + 2 + (MessageSlot::SIZE * MAX_QUEUE);

    fn enqueue(&mut self, slot: MessageSlot) -> Result<()> {
        require!((self.len as usize) < MAX_QUEUE, BridgeError::QueueFull);
        self.slots[self.tail as usize] = slot;
        self.tail = (self.tail + 1) % MAX_QUEUE as u16;
        self.len += 1;
        Ok(())
    }

    fn contains_nonce(&self, nonce: u64) -> bool {
        self.find_nonce(nonce).is_some()
    }

    fn find_nonce(&self, nonce: u64) -> Option<u16> {
        let mut idx = self.head;
        let mut remaining = self.len;
        while remaining > 0 {
            let slot = self.slots[idx as usize];
            if slot.status != STATUS_EMPTY && slot.nonce == nonce {
                return Some(idx);
            }
            idx = (idx + 1) % MAX_QUEUE as u16;
            remaining -= 1;
        }
        None
    }
}

#[derive(AnchorSerialize, AnchorDeserialize, Clone, Copy, Default)]
pub struct MessageSlot {
    pub nonce: u64,
    pub digest: [u8; 32],
    pub recipient: [u8; 32],
    pub amount: [u8; 32],
    pub payload_hash: [u8; 32],
    pub timestamp: i64,
    pub status: u8,
}

impl MessageSlot {
    pub const SIZE: usize = 8 + 32 + 32 + 32 + 32 + 8 + 1;
}

#[account]
pub struct Stakes {
    pub bump: u8,
    pub entries: [StakeEntry; RELAYER_COUNT],
}

impl Stakes {
    pub const SPACE: usize = 8 + 1 + (StakeEntry::SIZE * RELAYER_COUNT);
}

#[derive(AnchorSerialize, AnchorDeserialize, Clone, Copy, Default)]
pub struct StakeEntry {
    pub relayer: Pubkey,
    pub stake_lamports: u64,
    pub active: bool,
}

impl StakeEntry {
    pub const SIZE: usize = 32 + 8 + 1;
}

#[event]
pub struct BridgeInitialized {
    pub local_chain_id: u32,
    pub threshold: u8,
    pub challenge_window: u64,
    pub forced_inclusion_delay: u64,
}

#[event]
pub struct MessageQueued {
    pub nonce: u64,
    pub digest: [u8; 32],
    pub signer_count: u8,
    pub bitmap: [u8; 5],
}

#[event]
pub struct SettlementExecuted {
    pub nonce: u64,
    pub settled_at: i64,
    pub used_zk: bool,
}

#[event]
pub struct EmergencyPauseUpdated {
    pub paused: bool,
    pub signer_count: u8,
}

#[error_code]
pub enum BridgeError {
    #[msg("Bridge is paused")]
    BridgePaused,
    #[msg("Finality threshold not met")]
    FinalityNotMet,
    #[msg("Invalid destination chain")]
    InvalidDestinationChain,
    #[msg("Nonce already used")]
    NonceReused,
    #[msg("Insufficient signatures")]
    InsufficientSignatures,
    #[msg("Queue is full")]
    QueueFull,
    #[msg("Message not found")]
    MessageNotFound,
    #[msg("Invalid message status")]
    InvalidMessageStatus,
    #[msg("Challenge window has not elapsed")]
    ChallengeWindowNotElapsed,
    #[msg("Invalid zk proof")]
    InvalidZkProof,
    #[msg("Guardian threshold not met")]
    GuardianThresholdNotMet,
    #[msg("Guardian signer not authorized")]
    UnauthorizedGuardian,
    #[msg("Invalid threshold")]
    InvalidThreshold,
}

fn read_u64_be(message: &[u8; MESSAGE_LEN], start: usize) -> u64 {
    let mut output = [0u8; 8];
    output.copy_from_slice(&message[start..start + 8]);
    u64::from_be_bytes(output)
}

fn read_u32_be(message: &[u8; MESSAGE_LEN], start: usize) -> u32 {
    let mut output = [0u8; 4];
    output.copy_from_slice(&message[start..start + 4]);
    u32::from_be_bytes(output)
}

fn read_32(message: &[u8; MESSAGE_LEN], start: usize) -> [u8; 32] {
    let mut output = [0u8; 32];
    output.copy_from_slice(&message[start..start + 32]);
    output
}

fn read_5(message: &[u8; MESSAGE_LEN], start: usize) -> [u8; 5] {
    let mut output = [0u8; 5];
    output.copy_from_slice(&message[start..start + 5]);
    output
}

fn bit_count(bitmap: [u8; 5]) -> u8 {
    bitmap.iter().map(|b| b.count_ones() as u8).sum()
}

fn verify_groth16_proof_stub(proof: [u8; 32], digest: [u8; 32], validator_set_hash: [u8; 32]) -> Result<()> {
    let mut data = [0u8; 64];
    data[..32].copy_from_slice(&digest);
    data[32..].copy_from_slice(&validator_set_hash);
    let expected = blake3::hash(&data);
    require!(proof == *expected.as_bytes(), BridgeError::InvalidZkProof);
    Ok(())
}

fn count_guardian_signers(
    bridge: &BridgeConfig,
    first_signer: &Signer<'_>,
    extra_accounts: &[AccountInfo<'_>],
) -> Result<u8> {
    let mut seen = [false; RELAYER_COUNT];
    let mut total = 0u8;

    total += register_guardian(&bridge.guardians, &mut seen, first_signer.key())?;

    for account in extra_accounts {
        if !account.is_signer {
            continue;
        }
        total += register_guardian(&bridge.guardians, &mut seen, *account.key)?;
    }

    Ok(total)
}

fn register_guardian(guardians: &[Pubkey; RELAYER_COUNT], seen: &mut [bool; RELAYER_COUNT], key: Pubkey) -> Result<u8> {
    for (index, guardian) in guardians.iter().enumerate() {
        if *guardian == key {
            if !seen[index] {
                seen[index] = true;
                return Ok(1);
            }
            return Ok(0);
        }
    }
    err!(BridgeError::UnauthorizedGuardian)
}
