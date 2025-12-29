//! AeX402 Account Parsing
//!
//! Functions for parsing on-chain account data into typed structures.
//! Uses manual field-by-field parsing for portability across platforms.

const std = @import("std");
const constants = @import("constants.zig");
const types = @import("types.zig");

pub const Pubkey = types.Pubkey;

/// Account parsing errors
pub const ParseError = error{
    /// Account data too short
    DataTooShort,
    /// Invalid discriminator
    InvalidDiscriminator,
    /// Invalid account data
    InvalidData,
};

// ============================================================================
// Buffer Reading Helpers
// ============================================================================

fn readPubkey(data: []const u8, offset: usize) Pubkey {
    var result: Pubkey = undefined;
    @memcpy(&result, data[offset .. offset + 32]);
    return result;
}

fn readU8(data: []const u8, offset: usize) u8 {
    return data[offset];
}

fn readU16(data: []const u8, offset: usize) u16 {
    return std.mem.readInt(u16, data[offset..][0..2], .little);
}

fn readI16(data: []const u8, offset: usize) i16 {
    return std.mem.readInt(i16, data[offset..][0..2], .little);
}

fn readU32(data: []const u8, offset: usize) u32 {
    return std.mem.readInt(u32, data[offset..][0..4], .little);
}

fn readU64(data: []const u8, offset: usize) u64 {
    return std.mem.readInt(u64, data[offset..][0..8], .little);
}

fn readI64(data: []const u8, offset: usize) i64 {
    return std.mem.readInt(i64, data[offset..][0..8], .little);
}

fn readCandle(data: []const u8, offset: usize) types.Candle {
    return .{
        .open = readU32(data, offset),
        .high_d = readU16(data, offset + 4),
        .low_d = readU16(data, offset + 6),
        .close_d = readI16(data, offset + 8),
        .volume = readU16(data, offset + 10),
    };
}

// ============================================================================
// Pool Parsing - manual field-by-field
// ============================================================================

/// Parse a 2-token Pool from account data
pub fn parsePool(data: []const u8) ParseError!types.Pool {
    if (data.len < constants.POOL_SIZE) {
        return ParseError.DataTooShort;
    }

    // Check discriminator
    if (!std.mem.eql(u8, data[0..8], &constants.AccountDiscriminator.POOL)) {
        return ParseError.InvalidDiscriminator;
    }

    var pool: types.Pool = undefined;
    var offset: usize = 0;

    // Discriminator
    @memcpy(&pool.disc, data[0..8]);
    offset = 8;

    // Pubkeys (6 * 32 = 192 bytes)
    pool.authority = readPubkey(data, offset);
    offset += 32;
    pool.t0_mint = readPubkey(data, offset);
    offset += 32;
    pool.t1_mint = readPubkey(data, offset);
    offset += 32;
    pool.t0_vault = readPubkey(data, offset);
    offset += 32;
    pool.t1_vault = readPubkey(data, offset);
    offset += 32;
    pool.lp_mint = readPubkey(data, offset);
    offset += 32;

    // Amp fields (5 * 8 = 40 bytes)
    pool.amp = readU64(data, offset);
    offset += 8;
    pool.init_amp = readU64(data, offset);
    offset += 8;
    pool.tgt_amp = readU64(data, offset);
    offset += 8;
    pool.ramp_start = readI64(data, offset);
    offset += 8;
    pool.ramp_stop = readI64(data, offset);
    offset += 8;

    // Fee fields (2 * 8 = 16 bytes)
    pool.fee_bps = readU64(data, offset);
    offset += 8;
    pool.admin_pct = readU64(data, offset);
    offset += 8;

    // Balance fields (5 * 8 = 40 bytes)
    pool.bal0 = readU64(data, offset);
    offset += 8;
    pool.bal1 = readU64(data, offset);
    offset += 8;
    pool.lp_supply = readU64(data, offset);
    offset += 8;
    pool.admin0 = readU64(data, offset);
    offset += 8;
    pool.admin1 = readU64(data, offset);
    offset += 8;

    // Volume fields (2 * 8 = 16 bytes)
    pool.vol0 = readU64(data, offset);
    offset += 8;
    pool.vol1 = readU64(data, offset);
    offset += 8;

    // Flags (5 bytes + 3 padding = 8 bytes)
    pool.paused = readU8(data, offset);
    offset += 1;
    pool.bump = readU8(data, offset);
    offset += 1;
    pool.v0_bump = readU8(data, offset);
    offset += 1;
    pool.v1_bump = readU8(data, offset);
    offset += 1;
    pool.lp_bump = readU8(data, offset);
    offset += 1;
    offset += 3; // _pad[3]

    // Pending authority (32 + 8 = 40 bytes)
    pool.pending_auth = readPubkey(data, offset);
    offset += 32;
    pool.auth_time = readI64(data, offset);
    offset += 8;

    // Pending amp (8 + 8 = 16 bytes)
    pool.pending_amp = readU64(data, offset);
    offset += 8;
    pool.amp_time = readI64(data, offset);
    offset += 8;

    // Analytics section
    pool.trade_cnt = readU64(data, offset);
    offset += 8;
    pool.sum_trade = readU64(data, offset);
    offset += 8;
    pool.max_price = readU32(data, offset);
    offset += 4;
    pool.min_price = readU32(data, offset);
    offset += 4;
    pool.hour_slot = readU32(data, offset);
    offset += 4;
    pool.day_slot = readU32(data, offset);
    offset += 4;
    pool.hour_idx = readU8(data, offset);
    offset += 1;
    pool.day_idx = readU8(data, offset);
    offset += 1;
    offset += 6; // _pad2[6]

    // Bloom filter (128 bytes)
    @memcpy(&pool.bloom, data[offset .. offset + constants.BLOOM_SIZE]);
    offset += constants.BLOOM_SIZE;

    // Hourly candles (24 * 12 = 288 bytes)
    for (0..constants.OHLCV_24H) |i| {
        pool.hours[i] = readCandle(data, offset);
        offset += 12;
    }

    // Daily candles (7 * 12 = 84 bytes)
    for (0..constants.OHLCV_7D) |i| {
        pool.days[i] = readCandle(data, offset);
        offset += 12;
    }

    return pool;
}

/// Parse a 2-token Pool, returning null on error
pub fn parsePoolOptional(data: []const u8) ?types.Pool {
    return parsePool(data) catch null;
}

// ============================================================================
// NPool Parsing
// ============================================================================

/// Parse an N-token Pool from account data
pub fn parseNPool(data: []const u8) ParseError!types.NPool {
    if (data.len < constants.NPOOL_SIZE) {
        return ParseError.DataTooShort;
    }

    if (!std.mem.eql(u8, data[0..8], &constants.AccountDiscriminator.NPOOL)) {
        return ParseError.InvalidDiscriminator;
    }

    var pool: types.NPool = undefined;
    var offset: usize = 0;

    @memcpy(&pool.disc, data[0..8]);
    offset = 8;

    pool.authority = readPubkey(data, offset);
    offset += 32;

    pool.n_tokens = readU8(data, offset);
    offset += 1;
    pool.paused = readU8(data, offset);
    offset += 1;
    pool.bump = readU8(data, offset);
    offset += 1;
    offset += 5; // _pad[5]

    if (pool.n_tokens < 2 or pool.n_tokens > constants.MAX_TOKENS) {
        return ParseError.InvalidData;
    }

    pool.amp = readU64(data, offset);
    offset += 8;
    pool.fee_bps = readU64(data, offset);
    offset += 8;
    pool.admin_pct = readU64(data, offset);
    offset += 8;
    pool.lp_supply = readU64(data, offset);
    offset += 8;

    // Mints (8 * 32 = 256 bytes)
    for (0..constants.MAX_TOKENS) |i| {
        pool.mints[i] = readPubkey(data, offset);
        offset += 32;
    }

    // Vaults (8 * 32 = 256 bytes)
    for (0..constants.MAX_TOKENS) |i| {
        pool.vaults[i] = readPubkey(data, offset);
        offset += 32;
    }

    pool.lp_mint = readPubkey(data, offset);
    offset += 32;

    // Balances (8 * 8 = 64 bytes)
    for (0..constants.MAX_TOKENS) |i| {
        pool.balances[i] = readU64(data, offset);
        offset += 8;
    }

    // Admin fees (8 * 8 = 64 bytes)
    for (0..constants.MAX_TOKENS) |i| {
        pool.admin_fees[i] = readU64(data, offset);
        offset += 8;
    }

    pool.total_volume = readU64(data, offset);
    offset += 8;
    pool.trade_count = readU64(data, offset);
    offset += 8;
    pool.last_trade_slot = readU64(data, offset);

    return pool;
}

/// Parse an N-token Pool, returning null on error
pub fn parseNPoolOptional(data: []const u8) ?types.NPool {
    return parseNPool(data) catch null;
}

// ============================================================================
// Farm Parsing
// ============================================================================

const FARM_SIZE: usize = 120;

/// Parse a Farm account from data
pub fn parseFarm(data: []const u8) ParseError!types.Farm {
    if (data.len < FARM_SIZE) {
        return ParseError.DataTooShort;
    }

    if (!std.mem.eql(u8, data[0..8], &constants.AccountDiscriminator.FARM)) {
        return ParseError.InvalidDiscriminator;
    }

    var farm: types.Farm = undefined;
    var offset: usize = 0;

    @memcpy(&farm.disc, data[0..8]);
    offset = 8;

    farm.pool = readPubkey(data, offset);
    offset += 32;
    farm.reward_mint = readPubkey(data, offset);
    offset += 32;
    farm.reward_rate = readU64(data, offset);
    offset += 8;
    farm.start_time = readI64(data, offset);
    offset += 8;
    farm.end_time = readI64(data, offset);
    offset += 8;
    farm.total_staked = readU64(data, offset);
    offset += 8;
    farm.acc_reward = readU64(data, offset);
    offset += 8;
    farm.last_update = readI64(data, offset);

    return farm;
}

/// Parse Farm, returning null on error
pub fn parseFarmOptional(data: []const u8) ?types.Farm {
    return parseFarm(data) catch null;
}

// ============================================================================
// UserFarm Parsing
// ============================================================================

const USER_FARM_SIZE: usize = 96;

/// Parse a UserFarm account from data
pub fn parseUserFarm(data: []const u8) ParseError!types.UserFarm {
    if (data.len < USER_FARM_SIZE) {
        return ParseError.DataTooShort;
    }

    if (!std.mem.eql(u8, data[0..8], &constants.AccountDiscriminator.UFARM)) {
        return ParseError.InvalidDiscriminator;
    }

    var ufarm: types.UserFarm = undefined;
    var offset: usize = 0;

    @memcpy(&ufarm.disc, data[0..8]);
    offset = 8;

    ufarm.owner = readPubkey(data, offset);
    offset += 32;
    ufarm.farm = readPubkey(data, offset);
    offset += 32;
    ufarm.staked = readU64(data, offset);
    offset += 8;
    ufarm.reward_debt = readU64(data, offset);
    offset += 8;
    ufarm.lock_end = readI64(data, offset);

    return ufarm;
}

/// Parse UserFarm, returning null on error
pub fn parseUserFarmOptional(data: []const u8) ?types.UserFarm {
    return parseUserFarm(data) catch null;
}

// ============================================================================
// Lottery Parsing
// ============================================================================

const LOTTERY_SIZE: usize = 152;

/// Parse a Lottery account from data
pub fn parseLottery(data: []const u8) ParseError!types.Lottery {
    if (data.len < LOTTERY_SIZE) {
        return ParseError.DataTooShort;
    }

    if (!std.mem.eql(u8, data[0..8], &constants.AccountDiscriminator.LOTTERY)) {
        return ParseError.InvalidDiscriminator;
    }

    var lottery: types.Lottery = undefined;
    var offset: usize = 0;

    @memcpy(&lottery.disc, data[0..8]);
    offset = 8;

    lottery.pool = readPubkey(data, offset);
    offset += 32;
    lottery.authority = readPubkey(data, offset);
    offset += 32;
    lottery.lottery_vault = readPubkey(data, offset);
    offset += 32;
    lottery.ticket_price = readU64(data, offset);
    offset += 8;
    lottery.total_tickets = readU64(data, offset);
    offset += 8;
    lottery.prize_pool = readU64(data, offset);
    offset += 8;
    lottery.end_time = readI64(data, offset);
    offset += 8;
    lottery.winning_ticket = readU64(data, offset);
    offset += 8;
    lottery.drawn = readU8(data, offset);
    offset += 1;
    lottery.claimed = readU8(data, offset);

    return lottery;
}

/// Parse Lottery, returning null on error
pub fn parseLotteryOptional(data: []const u8) ?types.Lottery {
    return parseLottery(data) catch null;
}

// ============================================================================
// LotteryEntry Parsing
// ============================================================================

const LOTTERY_ENTRY_SIZE: usize = 88;

/// Parse a LotteryEntry account from data
pub fn parseLotteryEntry(data: []const u8) ParseError!types.LotteryEntry {
    if (data.len < LOTTERY_ENTRY_SIZE) {
        return ParseError.DataTooShort;
    }

    if (!std.mem.eql(u8, data[0..8], &constants.AccountDiscriminator.LOTENTRY)) {
        return ParseError.InvalidDiscriminator;
    }

    var entry: types.LotteryEntry = undefined;
    var offset: usize = 0;

    @memcpy(&entry.disc, data[0..8]);
    offset = 8;

    entry.owner = readPubkey(data, offset);
    offset += 32;
    entry.lottery = readPubkey(data, offset);
    offset += 32;
    entry.ticket_start = readU64(data, offset);
    offset += 8;
    entry.ticket_count = readU64(data, offset);

    return entry;
}

/// Parse LotteryEntry, returning null on error
pub fn parseLotteryEntryOptional(data: []const u8) ?types.LotteryEntry {
    return parseLotteryEntry(data) catch null;
}

// ============================================================================
// Virtual Pool Parsing
// ============================================================================

/// Parse GlobalHeader from virtual pool account data
pub fn parseGlobalHeader(data: []const u8) ParseError!types.GlobalHeader {
    if (data.len < constants.VP_HEADER_SIZE) {
        return ParseError.DataTooShort;
    }

    if (!std.mem.eql(u8, data[0..8], &constants.AccountDiscriminator.GPOOLS)) {
        return ParseError.InvalidDiscriminator;
    }

    var header: types.GlobalHeader = undefined;
    var offset: usize = 0;

    @memcpy(&header.disc, data[0..8]);
    offset = 8;

    header.num_slots = readU32(data, offset);
    offset += 4;
    header.next_pool_id = readU32(data, offset);
    offset += 4;
    header.fee_balance = readU64(data, offset);
    offset += 8;
    header.total_volume = readU64(data, offset);
    offset += 8;
    header.active_pools = readU32(data, offset);
    offset += 4;
    header.graduated_count = readU32(data, offset);
    offset += 4;
    header.flushed_count = readU32(data, offset);
    offset += 4;
    @memcpy(&header._reserved, data[offset .. offset + 20]);

    return header;
}

/// Get VPoolSlot data from global PDA at given index
pub fn getVPoolSlot(data: []const u8, slot_index: u32) ParseError![]const u8 {
    const offset = constants.VP_HEADER_SIZE + slot_index * constants.VP_SLOT_SIZE;
    if (offset + constants.VP_SLOT_SIZE > data.len) {
        return ParseError.DataTooShort;
    }
    return data[offset .. offset + constants.VP_SLOT_SIZE];
}

/// Parse VPoolClaimPDA from account data
pub fn parseVPoolClaimPDA(data: []const u8) ParseError!types.VPoolClaimPDA {
    if (data.len < 96) {
        return ParseError.DataTooShort;
    }

    if (!std.mem.eql(u8, data[0..8], &constants.AccountDiscriminator.VPCLAIM)) {
        return ParseError.InvalidDiscriminator;
    }

    var claim: types.VPoolClaimPDA = undefined;
    var offset: usize = 0;

    @memcpy(&claim.disc, data[0..8]);
    offset = 8;

    claim.pool_id = readU32(data, offset);
    offset += 4;
    offset += 4; // _pad
    claim.wallet = readPubkey(data, offset);
    offset += 32;
    claim.unclaimed = readU64(data, offset);
    offset += 8;
    claim.claimed = readU64(data, offset);
    offset += 8;
    claim.last_claim = readI64(data, offset);

    return claim;
}

// ============================================================================
// Generic Account Type Detection
// ============================================================================

/// Account types that can be detected by discriminator
pub const AccountType = enum {
    Pool,
    NPool,
    Farm,
    UserFarm,
    Lottery,
    LotteryEntry,
    MLBrain,
    GlobalVPool,
    VPoolClaim,
    Unknown,
};

/// Detect account type from discriminator
pub fn detectAccountType(data: []const u8) AccountType {
    if (data.len < 8) return .Unknown;

    const disc = data[0..8];

    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.POOL)) return .Pool;
    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.NPOOL)) return .NPool;
    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.FARM)) return .Farm;
    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.UFARM)) return .UserFarm;
    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.LOTTERY)) return .Lottery;
    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.LOTENTRY)) return .LotteryEntry;
    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.MLBRAIN)) return .MLBrain;
    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.GPOOLS)) return .GlobalVPool;
    if (std.mem.eql(u8, disc, &constants.AccountDiscriminator.VPCLAIM)) return .VPoolClaim;

    return .Unknown;
}

// ============================================================================
// Candle Reading Helpers
// ============================================================================

/// Read hourly candles from pool, properly ordered from oldest to newest
pub fn getHourlyCandlesOrdered(pool: *const types.Pool) [constants.OHLCV_24H]types.Candle {
    var result: [constants.OHLCV_24H]types.Candle = undefined;
    const start_idx = pool.hour_idx;

    for (0..constants.OHLCV_24H) |i| {
        const idx = (start_idx + 1 + i) % constants.OHLCV_24H;
        result[i] = pool.hours[idx];
    }

    return result;
}

/// Read daily candles from pool, properly ordered from oldest to newest
pub fn getDailyCandlesOrdered(pool: *const types.Pool) [constants.OHLCV_7D]types.Candle {
    var result: [constants.OHLCV_7D]types.Candle = undefined;
    const start_idx = pool.day_idx;

    for (0..constants.OHLCV_7D) |i| {
        const idx = (start_idx + 1 + i) % constants.OHLCV_7D;
        result[i] = pool.days[idx];
    }

    return result;
}

// ============================================================================
// Tests
// ============================================================================

test "detectAccountType" {
    var data: [16]u8 = undefined;

    // Pool
    @memcpy(data[0..8], &constants.AccountDiscriminator.POOL);
    try std.testing.expectEqual(AccountType.Pool, detectAccountType(&data));

    // Farm
    @memcpy(data[0..8], &constants.AccountDiscriminator.FARM);
    try std.testing.expectEqual(AccountType.Farm, detectAccountType(&data));

    // Unknown (random bytes)
    @memset(data[0..8], 0xFF);
    try std.testing.expectEqual(AccountType.Unknown, detectAccountType(&data));
}

test "parsePool discriminator check" {
    var data: [constants.POOL_SIZE]u8 = .{0} ** constants.POOL_SIZE;

    // Invalid discriminator should fail
    const result = parsePool(&data);
    try std.testing.expectError(ParseError.InvalidDiscriminator, result);

    // Valid discriminator should work
    @memcpy(data[0..8], &constants.AccountDiscriminator.POOL);
    const pool = try parsePool(&data);
    try std.testing.expect(pool.isValid());
}

test "parseNPool validates n_tokens" {
    var data: [constants.NPOOL_SIZE]u8 = .{0} ** constants.NPOOL_SIZE;
    @memcpy(data[0..8], &constants.AccountDiscriminator.NPOOL);

    // n_tokens = 0 should fail (at offset 40)
    data[40] = 0;
    try std.testing.expectError(ParseError.InvalidData, parseNPool(&data));

    // n_tokens = 9 should fail
    data[40] = 9;
    try std.testing.expectError(ParseError.InvalidData, parseNPool(&data));

    // n_tokens = 3 should work
    data[40] = 3;
    const pool = try parseNPool(&data);
    try std.testing.expectEqual(@as(u8, 3), pool.n_tokens);
}
