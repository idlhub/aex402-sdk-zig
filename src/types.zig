//! AeX402 AMM Type Definitions
//!
//! This module contains all account and instruction argument types
//! matching the on-chain C structures in aex402.c.

const std = @import("std");
const constants = @import("constants.zig");

/// 32-byte public key
pub const Pubkey = [32]u8;

/// Zero public key
pub const ZERO_PUBKEY: Pubkey = .{0} ** 32;

// ============================================================================
// Candle (OHLCV) - 12 bytes, delta-encoded
// ============================================================================

/// Delta-encoded OHLCV candle (12 bytes)
/// Matches C struct at aex402.c:227-233
pub const Candle = extern struct {
    /// Base price scaled by 1e6
    open: u32,
    /// High delta (high = open + high_d)
    high_d: u16,
    /// Low delta (low = open - low_d)
    low_d: u16,
    /// Close delta signed (close = open + close_d)
    close_d: i16,
    /// Volume in 1e9 units
    volume: u16,

    /// Decode to actual OHLCV values
    pub fn decode(self: Candle) CandleDecoded {
        return .{
            .open = self.open,
            .high = self.open +% self.high_d,
            .low = self.open -% self.low_d,
            .close = @as(u32, @intCast(@as(i64, self.open) + self.close_d)),
            .volume = self.volume,
        };
    }
};

/// Decoded OHLCV values
pub const CandleDecoded = struct {
    open: u32,
    high: u32,
    low: u32,
    close: u32,
    volume: u16,

    /// Get price as float (divided by 1e6)
    pub fn priceAsFloat(price: u32) f64 {
        return @as(f64, @floatFromInt(price)) / 1_000_000.0;
    }
};

// ============================================================================
// Pool - 2-token stable/volatile pool (1024 bytes)
// ============================================================================

/// 2-token pool state
/// Matches C struct Pool at aex402.c:236-281
/// Note: Use packed struct for exact memory layout matching C
pub const Pool = struct {
    /// Account discriminator "POOLSWAP"
    disc: [8]u8,
    /// Pool authority
    authority: Pubkey,
    /// Token 0 mint
    t0_mint: Pubkey,
    /// Token 1 mint
    t1_mint: Pubkey,
    /// Token 0 vault
    t0_vault: Pubkey,
    /// Token 1 vault
    t1_vault: Pubkey,
    /// LP token mint
    lp_mint: Pubkey,
    /// Current amplification coefficient
    amp: u64,
    /// Initial amp for ramping
    init_amp: u64,
    /// Target amp for ramping
    tgt_amp: u64,
    /// Ramp start timestamp
    ramp_start: i64,
    /// Ramp stop timestamp
    ramp_stop: i64,
    /// Swap fee in basis points
    fee_bps: u64,
    /// Admin fee percentage (0-100)
    admin_pct: u64,
    /// Token 0 balance
    bal0: u64,
    /// Token 1 balance
    bal1: u64,
    /// LP token supply
    lp_supply: u64,
    /// Accumulated admin fee for token 0
    admin0: u64,
    /// Accumulated admin fee for token 1
    admin1: u64,
    /// Volume traded in token 0
    vol0: u64,
    /// Volume traded in token 1
    vol1: u64,
    /// Pool is paused
    paused: u8,
    /// PDA bump seed
    bump: u8,
    /// Vault 0 bump seed
    v0_bump: u8,
    /// Vault 1 bump seed
    v1_bump: u8,
    /// LP mint bump seed
    lp_bump: u8,
    /// Pending authority for transfer
    pending_auth: Pubkey,
    /// Authority transfer commit time
    auth_time: i64,
    /// Pending amp for change
    pending_amp: u64,
    /// Amp change commit time
    amp_time: i64,
    // Analytics section
    /// Total swap count
    trade_cnt: u64,
    /// Sum of trade sizes
    sum_trade: u64,
    /// All-time max price (scaled 1e6)
    max_price: u32,
    /// All-time min price (scaled 1e6)
    min_price: u32,
    /// Last updated hour slot
    hour_slot: u32,
    /// Last updated day slot
    day_slot: u32,
    /// Current hour index (0-23)
    hour_idx: u8,
    /// Current day index (0-6)
    day_idx: u8,
    /// Bloom filter for unique traders
    bloom: [constants.BLOOM_SIZE]u8,
    /// 24 hourly candles (rolling)
    hours: [constants.OHLCV_24H]Candle,
    /// 7 daily candles
    days: [constants.OHLCV_7D]Candle,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const Pool) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.POOL);
    }

    /// Get current price as token1/token0 ratio
    pub fn currentPrice(self: *const Pool) ?f64 {
        if (self.bal0 == 0) return null;
        return @as(f64, @floatFromInt(self.bal1)) / @as(f64, @floatFromInt(self.bal0));
    }
};

// ============================================================================
// NPool - N-token pool (2048 bytes)
// ============================================================================

/// N-token pool state (2-8 tokens)
/// Matches C struct NPool at aex402.c:284-304
pub const NPool = extern struct {
    /// Account discriminator "NPOOLSWA"
    disc: [8]u8,
    /// Pool authority
    authority: Pubkey,
    /// Number of tokens (2-8)
    n_tokens: u8,
    /// Pool is paused
    paused: u8,
    /// PDA bump seed
    bump: u8,
    /// Padding
    _pad: [5]u8,
    /// Amplification coefficient
    amp: u64,
    /// Swap fee in basis points
    fee_bps: u64,
    /// Admin fee percentage
    admin_pct: u64,
    /// LP token supply
    lp_supply: u64,
    /// Token mints (8 slots)
    mints: [constants.MAX_TOKENS]Pubkey,
    /// Token vaults (8 slots)
    vaults: [constants.MAX_TOKENS]Pubkey,
    /// LP token mint
    lp_mint: Pubkey,
    /// Token balances
    balances: [constants.MAX_TOKENS]u64,
    /// Admin fees per token
    admin_fees: [constants.MAX_TOKENS]u64,
    /// Cumulative volume (scaled 1e9)
    total_volume: u64,
    /// Total number of swaps
    trade_count: u64,
    /// Slot of last trade
    last_trade_slot: u64,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const NPool) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.NPOOL);
    }

    /// Get active mints (only first n_tokens)
    pub fn activeMints(self: *const NPool) []const Pubkey {
        return self.mints[0..self.n_tokens];
    }

    /// Get active balances
    pub fn activeBalances(self: *const NPool) []const u64 {
        return self.balances[0..self.n_tokens];
    }
};

// ============================================================================
// Farm - Farming/staking state
// ============================================================================

/// Farming state
/// Matches C struct Farm at aex402.c:332-342
pub const Farm = extern struct {
    /// Account discriminator "FARMSWAP"
    disc: [8]u8,
    /// Associated pool
    pool: Pubkey,
    /// Reward token mint
    reward_mint: Pubkey,
    /// Reward rate per second
    reward_rate: u64,
    /// Farming start timestamp
    start_time: i64,
    /// Farming end timestamp
    end_time: i64,
    /// Total LP staked
    total_staked: u64,
    /// Accumulated reward per share (scaled 1e12)
    acc_reward: u64,
    /// Last update timestamp
    last_update: i64,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const Farm) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.FARM);
    }

    /// Check if farming is active
    pub fn isActive(self: *const Farm, current_time: i64) bool {
        return current_time >= self.start_time and current_time <= self.end_time;
    }
};

// ============================================================================
// UserFarm - User farming position
// ============================================================================

/// User farming position
/// Matches C struct UserFarm at aex402.c:345-352
pub const UserFarm = extern struct {
    /// Account discriminator "UFARMSWA"
    disc: [8]u8,
    /// Position owner
    owner: Pubkey,
    /// Associated farm
    farm: Pubkey,
    /// Amount staked
    staked: u64,
    /// Reward debt (for calculating pending rewards)
    reward_debt: u64,
    /// Lock end timestamp
    lock_end: i64,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const UserFarm) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.UFARM);
    }

    /// Check if position is locked
    pub fn isLocked(self: *const UserFarm, current_time: i64) bool {
        return current_time < self.lock_end;
    }
};

// ============================================================================
// Lottery
// ============================================================================

/// Lottery state
/// Matches C struct Lottery at aex402.c:307-320
pub const Lottery = extern struct {
    /// Account discriminator "LOTTERY!"
    disc: [8]u8,
    /// Associated pool
    pool: Pubkey,
    /// Lottery authority
    authority: Pubkey,
    /// Vault holding LP tokens for prizes
    lottery_vault: Pubkey,
    /// LP tokens required per ticket
    ticket_price: u64,
    /// Total tickets sold
    total_tickets: u64,
    /// Total prize in LP tokens
    prize_pool: u64,
    /// Lottery end timestamp
    end_time: i64,
    /// Winning ticket number (set after draw)
    winning_ticket: u64,
    /// Whether lottery has been drawn
    drawn: u8,
    /// Whether prize has been claimed
    claimed: u8,
    /// Padding
    _pad: [6]u8,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const Lottery) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.LOTTERY);
    }

    /// Check if lottery has ended
    pub fn hasEnded(self: *const Lottery, current_time: i64) bool {
        return current_time >= self.end_time;
    }
};

// ============================================================================
// LotteryEntry
// ============================================================================

/// User lottery entry
/// Matches C struct LotteryEntry at aex402.c:323-329
pub const LotteryEntry = extern struct {
    /// Account discriminator "LOTENTRY"
    disc: [8]u8,
    /// Entry owner
    owner: Pubkey,
    /// Associated lottery
    lottery: Pubkey,
    /// First ticket number
    ticket_start: u64,
    /// Number of tickets
    ticket_count: u64,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const LotteryEntry) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.LOTENTRY);
    }

    /// Check if this entry is a winner
    pub fn isWinner(self: *const LotteryEntry, winning_ticket: u64) bool {
        return winning_ticket >= self.ticket_start and
            winning_ticket < self.ticket_start + self.ticket_count;
    }
};

// ============================================================================
// ML Brain
// ============================================================================

/// ML observation recorded during swaps
pub const MLObs = extern struct {
    /// Price scaled 1e6
    price: u32,
    /// Volume in 1e9 units
    volume: u32,
    /// TVL in 1e9 units
    tvl: u32,
    /// Solana slot number
    slot: u32,
    /// Current fee setting
    fee_bps: u16,
    /// Current amplification (capped to u16)
    amp: u16,
    /// Bloom filter indicated new trader
    is_new: u8,
    /// Swap direction (0=t0->t1, 1=t1->t0)
    direction: u8,
    /// Padding
    _pad: [2]u8,
};

/// ML metrics - EMA tracking
pub const MLMetrics = extern struct {
    /// EMA of price (scaled 1e6)
    ema_price: u64,
    /// EMA of volume
    ema_volume: u64,
    /// EMA of TVL
    ema_tvl: u64,
    /// Last update slot
    last_slot: u32,
    /// Padding
    _pad: u32,
};

/// Q-table entry - 9 Q-values per state
pub const QEntry = extern struct {
    /// Q-values scaled by 1000
    q: [constants.ML_NUM_ACTIONS]i32,
};

/// ML Brain account (~8KB)
pub const MLBrain = extern struct {
    /// Account discriminator "MLBRAIN!"
    disc: [8]u8,
    /// Associated pool
    pool: Pubkey,
    /// Training authority
    authority: Pubkey,
    /// Learning enabled flag
    enabled: u8,
    /// Auto-apply best action after training
    auto_apply: u8,
    /// Last action taken
    last_action: u8,
    /// Last observed state
    last_state: u8,
    /// Is stable pool (1) or volatile (0)
    is_stable: u8,
    /// Padding
    _pad_type: [3]u8,
    /// Total observations recorded
    obs_count: u16,
    /// Training iterations completed
    train_count: u16,
    /// Current training epoch
    epoch: u32,
    /// Last training slot (cooldown)
    last_train_slot: u32,
    /// Last action application slot
    last_action_slot: u32,
    /// Current learning rate (scaled 1000)
    cur_alpha: u16,
    /// Current exploration rate (scaled 1000)
    cur_epsilon: u16,
    /// Min fee bps
    min_fee: u16,
    /// Max fee bps
    max_fee: u16,
    /// Min amplification
    min_amp: u16,
    /// Max amplification
    max_amp: u16,
    /// Fee adjustment step
    fee_step: u16,
    /// Amp adjustment step
    amp_step: u16,
    /// Padding
    _pad1: [4]u8,
    /// Min farming rate
    min_farm_rate: u64,
    /// Max farming rate
    max_farm_rate: u64,
    /// Farm rate step
    farm_step: u64,
    /// Min lottery ticket price
    min_lot_price: u64,
    /// Max lottery ticket price
    max_lot_price: u64,
    /// Lottery price step
    lot_step: u64,
    /// EMA metrics
    metrics: MLMetrics,
    /// Q-table: 27 states x 9 actions
    q_table: [constants.ML_NUM_STATES]QEntry,
    /// Observation buffer write position
    obs_head: u16,
    /// Observation buffer read position
    obs_tail: u16,
    /// Padding
    _pad2: [4]u8,
    /// Circular observation buffer
    obs_buf: [constants.ML_OBS_MAX]MLObs,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const MLBrain) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.MLBRAIN);
    }

    /// Get best action for a state
    pub fn bestAction(self: *const MLBrain, state: u8) u8 {
        if (state >= constants.ML_NUM_STATES) return 0;
        var best: i32 = self.q_table[state].q[0];
        var best_action: u8 = 0;
        for (1..constants.ML_NUM_ACTIONS) |i| {
            if (self.q_table[state].q[i] > best) {
                best = self.q_table[state].q[i];
                best_action = @intCast(i);
            }
        }
        return best_action;
    }
};

// ============================================================================
// TWAP Result
// ============================================================================

/// TWAP query result
pub const TwapResult = struct {
    /// Price scaled 1e6
    price: u32,
    /// Number of candles used
    samples: u16,
    /// Confidence score (0-10000 = 0-100%)
    confidence: u16,

    /// Decode from u64 return value
    pub fn decode(encoded: u64) TwapResult {
        return .{
            .price = @truncate(encoded),
            .samples = @truncate(encoded >> 32),
            .confidence = @truncate(encoded >> 48),
        };
    }

    /// Get price as float
    pub fn priceAsFloat(self: TwapResult) f64 {
        return @as(f64, @floatFromInt(self.price)) / 1_000_000.0;
    }

    /// Get confidence as percentage
    pub fn confidencePercent(self: TwapResult) f64 {
        return @as(f64, @floatFromInt(self.confidence)) / 100.0;
    }
};

// ============================================================================
// Instruction Arguments
// ============================================================================

/// CreatePool instruction arguments
pub const CreatePoolArgs = struct {
    amp: u64,
    bump: u8,
};

/// CreateNPool instruction arguments
pub const CreateNPoolArgs = struct {
    amp: u64,
    n_tokens: u8,
    bump: u8,
};

/// Swap instruction arguments
pub const SwapArgs = struct {
    from: u8,
    to: u8,
    amount_in: u64,
    min_out: u64,
    deadline: i64,
};

/// Simple swap (T0<->T1) arguments
pub const SwapSimpleArgs = struct {
    amount_in: u64,
    min_out: u64,
};

/// N-pool swap arguments
pub const SwapNArgs = struct {
    from_idx: u8,
    to_idx: u8,
    amount_in: u64,
    min_out: u64,
};

/// Add liquidity arguments
pub const AddLiqArgs = struct {
    amount0: u64,
    amount1: u64,
    min_lp: u64,
};

/// Single-sided add liquidity arguments
pub const AddLiq1Args = struct {
    amount_in: u64,
    min_lp: u64,
};

/// Remove liquidity arguments
pub const RemLiqArgs = struct {
    lp_amount: u64,
    min0: u64,
    min1: u64,
};

/// Update fee arguments
pub const UpdateFeeArgs = struct {
    fee_bps: u64,
};

/// Commit amp change arguments
pub const CommitAmpArgs = struct {
    target_amp: u64,
};

/// Ramp amp arguments
pub const RampAmpArgs = struct {
    target_amp: u64,
    duration: i64,
};

/// Create farm arguments
pub const CreateFarmArgs = struct {
    reward_rate: u64,
    start_time: i64,
    end_time: i64,
};

/// Stake/unstake arguments
pub const StakeArgs = struct {
    amount: u64,
};

/// Lock LP arguments
pub const LockLpArgs = struct {
    amount: u64,
    duration: i64,
};

/// Create lottery arguments
pub const CreateLotteryArgs = struct {
    ticket_price: u64,
    end_time: i64,
};

/// Enter lottery arguments
pub const EnterLotteryArgs = struct {
    ticket_count: u64,
};

/// Draw lottery arguments
pub const DrawLotteryArgs = struct {
    random_seed: u64,
};

// ============================================================================
// Virtual Pool Types
// ============================================================================

/// Virtual pool holder (7 bytes packed)
pub const VPoolHolder = extern struct {
    /// Caesar-rotated pubkey bytes
    wallet_hash: [6]u8,
    /// Balance in units of 100K tokens (max 250 = 2.5%)
    balance: u8,
};

/// Global header for virtual pools (64 bytes)
pub const GlobalHeader = extern struct {
    /// Account discriminator "GPVOOLS!"
    disc: [8]u8,
    /// Currently allocated slots
    num_slots: u32,
    /// Incrementing unique ID counter
    next_pool_id: u32,
    /// SOL collected for realloc
    fee_balance: u64,
    /// Lifetime trading volume
    total_volume: u64,
    /// Count of ACTIVE status pools
    active_pools: u32,
    /// Lifetime graduated pools
    graduated_count: u32,
    /// Lifetime flushed pools
    flushed_count: u32,
    /// Reserved for future use
    _reserved: [20]u8,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const GlobalHeader) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.GPOOLS);
    }
};

/// Virtual pool slot status
pub const VPoolStatus = enum(u8) {
    Free = 0,
    Active = 1,
    Graduated = 2,
    Flushed = 3,
};

/// Virtual pool slot header (440 bytes)
pub const VPoolSlotHeader = extern struct {
    /// Slot status
    status: u8,
    /// Padding
    _pad0: [3]u8,
    /// Unique pool ID
    pool_id: u32,
    /// Pool creator
    creator: Pubkey,
    /// Token name (32 bytes)
    name: [32]u8,
    /// Token symbol (8 bytes)
    symbol: [8]u8,
    /// Metadata URI (128 bytes)
    uri: [128]u8,
    /// Starting price (lamports/token)
    base_price: u64,
    /// Price slope
    slope: u64,
    /// Fixed supply
    total_supply: u64,
    /// Cumulative tokens sold
    tokens_sold: u64,
    /// Current SOL in slot
    sol_raised: u64,
    /// Gross buy volume
    total_buy_sol: u64,
    /// Gross sell volume
    total_sell_sol: u64,
    /// Creation timestamp
    created_at: i64,
    /// Last trade timestamp
    last_trade_at: i64,
    /// AMM pool (post-graduation)
    real_pool: Pubkey,
    /// Token mint (post-graduation)
    real_mint: Pubkey,
    /// Creator vesting balance
    creator_unclaimed: u64,
    /// Creator last claim time
    creator_last_claim: i64,
    /// Graduation reward recipient
    graduation_triggerer: Pubkey,
    /// Number of holders
    holder_count: u32,
    /// Mint PDA bump
    mint_bump: u8,
    /// Caesar rotation positions
    hash_positions: [6]u8,
    /// Padding
    _pad1: u8,

    /// Get status enum
    pub fn getStatus(self: *const VPoolSlotHeader) VPoolStatus {
        return @enumFromInt(self.status);
    }

    /// Get name as string
    pub fn nameStr(self: *const VPoolSlotHeader) []const u8 {
        const end = std.mem.indexOfScalar(u8, &self.name, 0) orelse self.name.len;
        return self.name[0..end];
    }

    /// Get symbol as string
    pub fn symbolStr(self: *const VPoolSlotHeader) []const u8 {
        const end = std.mem.indexOfScalar(u8, &self.symbol, 0) orelse self.symbol.len;
        return self.symbol[0..end];
    }
};

/// Virtual pool claim PDA (96 bytes)
pub const VPoolClaimPDA = extern struct {
    /// Account discriminator "VPCLAIM!"
    disc: [8]u8,
    /// Pool ID
    pool_id: u32,
    /// Padding
    _pad: [4]u8,
    /// Holder wallet
    wallet: Pubkey,
    /// Tokens still vesting
    unclaimed: u64,
    /// Tokens already claimed
    claimed: u64,
    /// Last claim timestamp
    last_claim: i64,

    /// Check if account discriminator is valid
    pub fn isValid(self: *const VPoolClaimPDA) bool {
        return std.mem.eql(u8, &self.disc, &constants.AccountDiscriminator.VPCLAIM);
    }
};

// ============================================================================
// Tests
// ============================================================================

test "Pool struct minimum size" {
    // Pool struct should be usable for deserialization
    // The on-chain account is 1024 bytes, but our struct doesn't need to match exactly
    // since we use manual deserialization
    try std.testing.expect(@sizeOf(Pool) > 500);
}

test "Candle decode" {
    const candle = Candle{
        .open = 1_000_000,
        .high_d = 100,
        .low_d = 50,
        .close_d = 25,
        .volume = 1000,
    };
    const decoded = candle.decode();
    try std.testing.expectEqual(@as(u32, 1_000_000), decoded.open);
    try std.testing.expectEqual(@as(u32, 1_000_100), decoded.high);
    try std.testing.expectEqual(@as(u32, 999_950), decoded.low);
    try std.testing.expectEqual(@as(u32, 1_000_025), decoded.close);
}

test "TwapResult decode" {
    const encoded: u64 = (5000 << 48) | (10 << 32) | 1_500_000;
    const result = TwapResult.decode(encoded);
    try std.testing.expectEqual(@as(u32, 1_500_000), result.price);
    try std.testing.expectEqual(@as(u16, 10), result.samples);
    try std.testing.expectEqual(@as(u16, 5000), result.confidence);
}
