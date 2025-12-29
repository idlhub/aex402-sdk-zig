//! AeX402 Instruction Builders
//!
//! Functions to build instruction data for all AeX402 program handlers.
//! Each function returns the serialized instruction data ready to be
//! included in a Solana transaction.

const std = @import("std");
const constants = @import("constants.zig");
const types = @import("types.zig");

pub const Pubkey = types.Pubkey;
const Discriminator = constants.Discriminator;

// ============================================================================
// Instruction Data Builder
// ============================================================================

/// Instruction builder error
pub const BuildError = error{
    /// Buffer too small
    BufferTooSmall,
    /// Invalid arguments
    InvalidArguments,
};

/// Write u8 to buffer
fn writeU8(buf: []u8, offset: usize, value: u8) usize {
    buf[offset] = value;
    return offset + 1;
}

/// Write u16 little-endian to buffer
fn writeU16(buf: []u8, offset: usize, value: u16) usize {
    std.mem.writeInt(u16, buf[offset..][0..2], value, .little);
    return offset + 2;
}

/// Write u64 little-endian to buffer
fn writeU64(buf: []u8, offset: usize, value: u64) usize {
    std.mem.writeInt(u64, buf[offset..][0..8], value, .little);
    return offset + 8;
}

/// Write i64 little-endian to buffer
fn writeI64(buf: []u8, offset: usize, value: i64) usize {
    std.mem.writeInt(i64, buf[offset..][0..8], value, .little);
    return offset + 8;
}

/// Copy discriminator to buffer start
fn writeDiscriminator(buf: []u8, disc: [8]u8) void {
    @memcpy(buf[0..8], &disc);
}

// ============================================================================
// Pool Creation Instructions
// ============================================================================

/// Build createpool instruction data
/// Args: amp (u64), bump (u8)
/// Total: 17 bytes
pub fn buildCreatePool(buf: []u8, args: types.CreatePoolArgs) BuildError!usize {
    if (buf.len < 17) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.CREATEPOOL);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amp);
    offset = writeU8(buf, offset, args.bump);
    return offset;
}

/// Build createpn (N-pool) instruction data
/// Args: amp (u64), n_tokens (u8), bump (u8)
/// Total: 18 bytes
pub fn buildCreateNPool(buf: []u8, args: types.CreateNPoolArgs) BuildError!usize {
    if (buf.len < 18) return BuildError.BufferTooSmall;
    if (args.n_tokens < 2 or args.n_tokens > constants.MAX_TOKENS) {
        return BuildError.InvalidArguments;
    }

    writeDiscriminator(buf, Discriminator.CREATEPN);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amp);
    offset = writeU8(buf, offset, args.n_tokens);
    offset = writeU8(buf, offset, args.bump);
    return offset;
}

/// Build initt0v instruction data (8 bytes, discriminator only)
pub fn buildInitT0Vault(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.INITT0V);
    return 8;
}

/// Build initt1v instruction data
pub fn buildInitT1Vault(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.INITT1V);
    return 8;
}

/// Build initlpm instruction data
pub fn buildInitLpMint(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.INITLPM);
    return 8;
}

// ============================================================================
// Swap Instructions
// ============================================================================

/// Build swap instruction data
/// Args: from (u8), to (u8), amount_in (u64), min_out (u64), deadline (i64)
/// Total: 34 bytes
pub fn buildSwap(buf: []u8, args: types.SwapArgs) BuildError!usize {
    if (buf.len < 34) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.SWAP);
    var offset: usize = 8;
    offset = writeU8(buf, offset, args.from);
    offset = writeU8(buf, offset, args.to);
    offset = writeU64(buf, offset, args.amount_in);
    offset = writeU64(buf, offset, args.min_out);
    offset = writeI64(buf, offset, args.deadline);
    return offset;
}

/// Build swapt0t1 instruction data
/// Args: amount_in (u64), min_out (u64)
/// Total: 24 bytes
pub fn buildSwapT0T1(buf: []u8, args: types.SwapSimpleArgs) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.SWAPT0T1);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amount_in);
    offset = writeU64(buf, offset, args.min_out);
    return offset;
}

/// Build swapt1t0 instruction data
pub fn buildSwapT1T0(buf: []u8, args: types.SwapSimpleArgs) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.SWAPT1T0);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amount_in);
    offset = writeU64(buf, offset, args.min_out);
    return offset;
}

/// Build swapn (N-pool swap) instruction data
/// Args: from_idx (u8), to_idx (u8), amount_in (u64), min_out (u64)
/// Total: 26 bytes
pub fn buildSwapN(buf: []u8, args: types.SwapNArgs) BuildError!usize {
    if (buf.len < 26) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.SWAPN);
    var offset: usize = 8;
    offset = writeU8(buf, offset, args.from_idx);
    offset = writeU8(buf, offset, args.to_idx);
    offset = writeU64(buf, offset, args.amount_in);
    offset = writeU64(buf, offset, args.min_out);
    return offset;
}

/// Build migt0t1 (migration swap 0->1) instruction data
pub fn buildMigT0T1(buf: []u8, args: types.SwapSimpleArgs) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.MIGT0T1);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amount_in);
    offset = writeU64(buf, offset, args.min_out);
    return offset;
}

/// Build migt1t0 (migration swap 1->0) instruction data
pub fn buildMigT1T0(buf: []u8, args: types.SwapSimpleArgs) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.MIGT1T0);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amount_in);
    offset = writeU64(buf, offset, args.min_out);
    return offset;
}

// ============================================================================
// Liquidity Instructions
// ============================================================================

/// Build addliq instruction data
/// Args: amount0 (u64), amount1 (u64), min_lp (u64)
/// Total: 32 bytes
pub fn buildAddLiquidity(buf: []u8, args: types.AddLiqArgs) BuildError!usize {
    if (buf.len < 32) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.ADDLIQ);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amount0);
    offset = writeU64(buf, offset, args.amount1);
    offset = writeU64(buf, offset, args.min_lp);
    return offset;
}

/// Build addliq1 (single-sided) instruction data
/// Args: amount_in (u64), min_lp (u64)
/// Total: 24 bytes
pub fn buildAddLiquidity1(buf: []u8, args: types.AddLiq1Args) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.ADDLIQ1);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amount_in);
    offset = writeU64(buf, offset, args.min_lp);
    return offset;
}

/// Build remliq instruction data
/// Args: lp_amount (u64), min0 (u64), min1 (u64)
/// Total: 32 bytes
pub fn buildRemoveLiquidity(buf: []u8, args: types.RemLiqArgs) BuildError!usize {
    if (buf.len < 32) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.REMLIQ);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.lp_amount);
    offset = writeU64(buf, offset, args.min0);
    offset = writeU64(buf, offset, args.min1);
    return offset;
}

/// Build addliqn (N-pool add liquidity) instruction data
/// Args: amounts (up to 8 u64s), min_lp (u64)
/// Total: 8 + (n_tokens * 8) + 8 bytes
pub fn buildAddLiquidityN(buf: []u8, amounts: []const u64, min_lp: u64) BuildError!usize {
    if (amounts.len < 2 or amounts.len > constants.MAX_TOKENS) {
        return BuildError.InvalidArguments;
    }
    const required = 8 + amounts.len * 8 + 8;
    if (buf.len < required) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.ADDLIQN);
    var offset: usize = 8;
    for (amounts) |amt| {
        offset = writeU64(buf, offset, amt);
    }
    offset = writeU64(buf, offset, min_lp);
    return offset;
}

/// Build remliqn (N-pool remove liquidity) instruction data
/// Args: lp_amount (u64), min_amounts (up to 8 u64s)
/// Total: 8 + 8 + (n_tokens * 8) bytes
pub fn buildRemoveLiquidityN(buf: []u8, lp_amount: u64, min_amounts: []const u64) BuildError!usize {
    if (min_amounts.len < 2 or min_amounts.len > constants.MAX_TOKENS) {
        return BuildError.InvalidArguments;
    }
    const required = 8 + 8 + min_amounts.len * 8;
    if (buf.len < required) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.REMLIQN);
    var offset: usize = 8;
    offset = writeU64(buf, offset, lp_amount);
    for (min_amounts) |amt| {
        offset = writeU64(buf, offset, amt);
    }
    return offset;
}

// ============================================================================
// Admin Instructions
// ============================================================================

/// Build setpause instruction data
/// Args: paused (bool)
/// Total: 9 bytes
pub fn buildSetPause(buf: []u8, paused: bool) BuildError!usize {
    if (buf.len < 9) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.SETPAUSE);
    buf[8] = if (paused) 1 else 0;
    return 9;
}

/// Build updfee instruction data
/// Args: fee_bps (u64)
/// Total: 16 bytes
pub fn buildUpdateFee(buf: []u8, args: types.UpdateFeeArgs) BuildError!usize {
    if (buf.len < 16) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.UPDFEE);
    _ = writeU64(buf, 8, args.fee_bps);
    return 16;
}

/// Build wdrawfee (withdraw admin fees) instruction data
pub fn buildWithdrawFee(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.WDRAWFEE);
    return 8;
}

/// Build commitamp instruction data
/// Args: target_amp (u64)
/// Total: 16 bytes
pub fn buildCommitAmp(buf: []u8, args: types.CommitAmpArgs) BuildError!usize {
    if (buf.len < 16) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.COMMITAMP);
    _ = writeU64(buf, 8, args.target_amp);
    return 16;
}

/// Build rampamp instruction data
/// Args: target_amp (u64), duration (i64)
/// Total: 24 bytes
pub fn buildRampAmp(buf: []u8, args: types.RampAmpArgs) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.RAMPAMP);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.target_amp);
    offset = writeI64(buf, offset, args.duration);
    return offset;
}

/// Build stopramp instruction data
pub fn buildStopRamp(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.STOPRAMP);
    return 8;
}

/// Build initauth (initiate authority transfer) instruction data
pub fn buildInitAuth(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.INITAUTH);
    return 8;
}

/// Build complauth (complete authority transfer) instruction data
pub fn buildCompleteAuth(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.COMPLAUTH);
    return 8;
}

/// Build cancelauth instruction data
pub fn buildCancelAuth(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.CANCELAUTH);
    return 8;
}

// ============================================================================
// Farming Instructions
// ============================================================================

/// Build createfarm instruction data
/// Args: reward_rate (u64), start_time (i64), end_time (i64)
/// Total: 32 bytes
pub fn buildCreateFarm(buf: []u8, args: types.CreateFarmArgs) BuildError!usize {
    if (buf.len < 32) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.CREATEFARM);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.reward_rate);
    offset = writeI64(buf, offset, args.start_time);
    offset = writeI64(buf, offset, args.end_time);
    return offset;
}

/// Build stakelp instruction data
/// Args: amount (u64)
/// Total: 16 bytes
pub fn buildStakeLp(buf: []u8, args: types.StakeArgs) BuildError!usize {
    if (buf.len < 16) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.STAKELP);
    _ = writeU64(buf, 8, args.amount);
    return 16;
}

/// Build unstakelp instruction data
pub fn buildUnstakeLp(buf: []u8, args: types.StakeArgs) BuildError!usize {
    if (buf.len < 16) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.UNSTAKELP);
    _ = writeU64(buf, 8, args.amount);
    return 16;
}

/// Build claimfarm instruction data
pub fn buildClaimFarm(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.CLAIMFARM);
    return 8;
}

/// Build locklp instruction data
/// Args: amount (u64), duration (i64)
/// Total: 24 bytes
pub fn buildLockLp(buf: []u8, args: types.LockLpArgs) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.LOCKLP);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.amount);
    offset = writeI64(buf, offset, args.duration);
    return offset;
}

/// Build claimulp (claim unlocked LP) instruction data
pub fn buildClaimUnlockedLp(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.CLAIMULP);
    return 8;
}

// ============================================================================
// Lottery Instructions
// ============================================================================

/// Build createlot instruction data
/// Args: ticket_price (u64), end_time (i64)
/// Total: 24 bytes
pub fn buildCreateLottery(buf: []u8, args: types.CreateLotteryArgs) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.CREATELOT);
    var offset: usize = 8;
    offset = writeU64(buf, offset, args.ticket_price);
    offset = writeI64(buf, offset, args.end_time);
    return offset;
}

/// Build enterlot instruction data
/// Args: ticket_count (u64)
/// Total: 16 bytes
pub fn buildEnterLottery(buf: []u8, args: types.EnterLotteryArgs) BuildError!usize {
    if (buf.len < 16) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.ENTERLOT);
    _ = writeU64(buf, 8, args.ticket_count);
    return 16;
}

/// Build drawlot instruction data
/// Args: random_seed (u64)
/// Total: 16 bytes
pub fn buildDrawLottery(buf: []u8, args: types.DrawLotteryArgs) BuildError!usize {
    if (buf.len < 16) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.DRAWLOT);
    _ = writeU64(buf, 8, args.random_seed);
    return 16;
}

/// Build claimlot instruction data
pub fn buildClaimLottery(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.CLAIMLOT);
    return 8;
}

// ============================================================================
// TWAP Oracle Instructions
// ============================================================================

/// Build gettwap instruction data
/// Args: window (TwapWindow enum)
/// Total: 9 bytes
pub fn buildGetTwap(buf: []u8, window: constants.TwapWindow) BuildError!usize {
    if (buf.len < 9) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.GETTWAP);
    buf[8] = @intFromEnum(window);
    return 9;
}

// ============================================================================
// Circuit Breaker Instructions
// ============================================================================

/// Build setcb instruction data
/// Args: price_dev_bps (u64), volume_mult (u64), cooldown_slots (u64), auto_resume_slots (u64)
/// Total: 40 bytes
pub fn buildSetCircuitBreaker(
    buf: []u8,
    price_dev_bps: u64,
    volume_mult: u64,
    cooldown_slots: u64,
    auto_resume_slots: u64,
) BuildError!usize {
    if (buf.len < 40) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.SETCB);
    var offset: usize = 8;
    offset = writeU64(buf, offset, price_dev_bps);
    offset = writeU64(buf, offset, volume_mult);
    offset = writeU64(buf, offset, cooldown_slots);
    offset = writeU64(buf, offset, auto_resume_slots);
    return offset;
}

/// Build resetcb instruction data
pub fn buildResetCircuitBreaker(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.RESETCB);
    return 8;
}

// ============================================================================
// Rate Limiting Instructions
// ============================================================================

/// Build setrl instruction data
/// Args: max_vol (u64), max_swaps (u32)
/// Total: 20 bytes
pub fn buildSetRateLimit(buf: []u8, max_vol: u64, max_swaps: u32) BuildError!usize {
    if (buf.len < 20) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.SETRL);
    var offset: usize = 8;
    offset = writeU64(buf, offset, max_vol);
    std.mem.writeInt(u32, buf[offset..][0..4], max_swaps, .little);
    return offset + 4;
}

// ============================================================================
// Virtual Pool Instructions
// ============================================================================

/// Build initglobal instruction data
pub fn buildInitGlobal(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.INITGLOBAL);
    return 8;
}

/// Build vpcreate instruction data
/// Args: name (32), symbol (8), uri (128), base_price (u64), slope (u64), total_supply (u64)
/// Total: 8 + 32 + 8 + 128 + 24 = 200 bytes
pub fn buildVPoolCreate(
    buf: []u8,
    name: []const u8,
    symbol: []const u8,
    uri: []const u8,
    base_price: u64,
    slope: u64,
    total_supply: u64,
) BuildError!usize {
    if (buf.len < 200) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.VPCREATE);
    var offset: usize = 8;

    // Name (32 bytes, zero-padded)
    @memset(buf[offset .. offset + 32], 0);
    const name_len = @min(name.len, 32);
    @memcpy(buf[offset .. offset + name_len], name[0..name_len]);
    offset += 32;

    // Symbol (8 bytes, zero-padded)
    @memset(buf[offset .. offset + 8], 0);
    const symbol_len = @min(symbol.len, 8);
    @memcpy(buf[offset .. offset + symbol_len], symbol[0..symbol_len]);
    offset += 8;

    // URI (128 bytes, zero-padded)
    @memset(buf[offset .. offset + 128], 0);
    const uri_len = @min(uri.len, 128);
    @memcpy(buf[offset .. offset + uri_len], uri[0..uri_len]);
    offset += 128;

    offset = writeU64(buf, offset, base_price);
    offset = writeU64(buf, offset, slope);
    offset = writeU64(buf, offset, total_supply);
    return offset;
}

/// Build vpbuy instruction data
/// Args: sol_amount (u64), min_tokens (u64)
/// Total: 24 bytes
pub fn buildVPoolBuy(buf: []u8, sol_amount: u64, min_tokens: u64) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.VPBUY);
    var offset: usize = 8;
    offset = writeU64(buf, offset, sol_amount);
    offset = writeU64(buf, offset, min_tokens);
    return offset;
}

/// Build vpsell instruction data
/// Args: token_amount (u64), min_sol (u64)
/// Total: 24 bytes
pub fn buildVPoolSell(buf: []u8, token_amount: u64, min_sol: u64) BuildError!usize {
    if (buf.len < 24) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.VPSELL);
    var offset: usize = 8;
    offset = writeU64(buf, offset, token_amount);
    offset = writeU64(buf, offset, min_sol);
    return offset;
}

/// Build vpflush instruction data
/// Args: slot_index (u32)
/// Total: 12 bytes
pub fn buildVPoolFlush(buf: []u8, slot_index: u32) BuildError!usize {
    if (buf.len < 12) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.VPFLUSH);
    std.mem.writeInt(u32, buf[8..12], slot_index, .little);
    return 12;
}

/// Build vpgrad instruction data
/// Args: slot_index (u32)
/// Total: 12 bytes
pub fn buildVPoolGraduate(buf: []u8, slot_index: u32) BuildError!usize {
    if (buf.len < 12) return BuildError.BufferTooSmall;

    writeDiscriminator(buf, Discriminator.VPGRAD);
    std.mem.writeInt(u32, buf[8..12], slot_index, .little);
    return 12;
}

/// Build vpclaim instruction data
pub fn buildVPoolClaim(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.VPCLAIM);
    return 8;
}

/// Build claimcrt (creator claim) instruction data
pub fn buildVPoolCreatorClaim(buf: []u8) BuildError!usize {
    if (buf.len < 8) return BuildError.BufferTooSmall;
    writeDiscriminator(buf, Discriminator.CLAIMCRT);
    return 8;
}

// ============================================================================
// Tests
// ============================================================================

test "buildCreatePool" {
    var buf: [32]u8 = undefined;
    const len = try buildCreatePool(&buf, .{ .amp = 100, .bump = 255 });

    try std.testing.expectEqual(@as(usize, 17), len);
    try std.testing.expectEqualSlices(u8, &Discriminator.CREATEPOOL, buf[0..8]);

    const amp = std.mem.readInt(u64, buf[8..16], .little);
    try std.testing.expectEqual(@as(u64, 100), amp);
    try std.testing.expectEqual(@as(u8, 255), buf[16]);
}

test "buildSwap" {
    var buf: [64]u8 = undefined;
    const len = try buildSwap(&buf, .{
        .from = 0,
        .to = 1,
        .amount_in = 1000000,
        .min_out = 990000,
        .deadline = 1700000000,
    });

    try std.testing.expectEqual(@as(usize, 34), len);
    try std.testing.expectEqualSlices(u8, &Discriminator.SWAP, buf[0..8]);
}

test "buildAddLiquidity" {
    var buf: [64]u8 = undefined;
    const len = try buildAddLiquidity(&buf, .{
        .amount0 = 1000000,
        .amount1 = 1000000,
        .min_lp = 999000,
    });

    try std.testing.expectEqual(@as(usize, 32), len);
}

test "buildSetPause" {
    var buf: [16]u8 = undefined;

    _ = try buildSetPause(&buf, true);
    try std.testing.expectEqual(@as(u8, 1), buf[8]);

    _ = try buildSetPause(&buf, false);
    try std.testing.expectEqual(@as(u8, 0), buf[8]);
}

test "buffer too small" {
    var buf: [4]u8 = undefined;
    try std.testing.expectError(BuildError.BufferTooSmall, buildCreatePool(&buf, .{ .amp = 100, .bump = 255 }));
}
