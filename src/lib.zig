//! AeX402 AMM SDK for Zig
//!
//! A complete Zig SDK for interacting with the AeX402 AMM program on Solana.
//!
//! ## Features
//!
//! - Constants: Program ID, discriminators, error codes
//! - Types: Pool, NPool, Farm, Lottery, ML Brain, Virtual Pool structures
//! - Math: Newton's method stable swap calculations (calcD, calcY, simulateSwap)
//! - Accounts: Parsing functions for all account types
//! - Instructions: Builders for all 55+ instruction handlers
//! - PDA: Program Derived Address seed construction utilities
//!
//! ## Example Usage
//!
//! ```zig
//! const aex402 = @import("aex402");
//!
//! // Build a swap instruction
//! var buf: [64]u8 = undefined;
//! const len = try aex402.instructions.buildSwapT0T1(&buf, .{
//!     .amount_in = 1_000_000,
//!     .min_out = 990_000,
//! });
//!
//! // Simulate the swap off-chain
//! const output = try aex402.math.simulateSwap(
//!     pool.bal0, pool.bal1,
//!     1_000_000, pool.amp, pool.fee_bps
//! );
//!
//! // Parse pool account data
//! const pool = try aex402.accounts.parsePool(account_data);
//! ```
//!
//! ## Program Info
//!
//! - Program ID: 3AMM53MsJZy2Jvf7PeHHga3bsGjWV4TSaYz29WUtcdje
//! - Network: Solana Devnet
//!

pub const constants = @import("constants.zig");
pub const types = @import("types.zig");
pub const math = @import("math.zig");
pub const accounts = @import("accounts.zig");
pub const instructions = @import("instructions.zig");
pub const pda = @import("pda.zig");

// Re-export commonly used types at top level
pub const Pubkey = types.Pubkey;
pub const ZERO_PUBKEY = types.ZERO_PUBKEY;
pub const Pool = types.Pool;
pub const NPool = types.NPool;
pub const Farm = types.Farm;
pub const UserFarm = types.UserFarm;
pub const Lottery = types.Lottery;
pub const LotteryEntry = types.LotteryEntry;
pub const MLBrain = types.MLBrain;
pub const Candle = types.Candle;
pub const TwapResult = types.TwapResult;

// Re-export constants
pub const PROGRAM_ID = constants.PROGRAM_ID;
pub const PROGRAM_ID_STR = constants.PROGRAM_ID_STR;
pub const Discriminator = constants.Discriminator;
pub const AccountDiscriminator = constants.AccountDiscriminator;
pub const AeX402Error = constants.AeX402Error;
pub const TwapWindow = constants.TwapWindow;

// Re-export math functions
pub const calcD = math.calcD;
pub const calcY = math.calcY;
pub const simulateSwap = math.simulateSwap;
pub const calcLpTokens = math.calcLpTokens;
pub const calcWithdraw = math.calcWithdraw;
pub const getCurrentAmp = math.getCurrentAmp;
pub const calcPriceImpactBps = math.calcPriceImpactBps;
pub const calcMinOutput = math.calcMinOutput;
pub const MathError = math.MathError;

// Re-export account parsing
pub const parsePool = accounts.parsePool;
pub const parseNPool = accounts.parseNPool;
pub const parseFarm = accounts.parseFarm;
pub const parseUserFarm = accounts.parseUserFarm;
pub const parseLottery = accounts.parseLottery;
pub const parseLotteryEntry = accounts.parseLotteryEntry;
pub const parseMLBrain = accounts.parseMLBrain;
pub const detectAccountType = accounts.detectAccountType;
pub const ParseError = accounts.ParseError;

// Re-export instruction builders
pub const buildCreatePool = instructions.buildCreatePool;
pub const buildSwap = instructions.buildSwap;
pub const buildSwapT0T1 = instructions.buildSwapT0T1;
pub const buildSwapT1T0 = instructions.buildSwapT1T0;
pub const buildAddLiquidity = instructions.buildAddLiquidity;
pub const buildRemoveLiquidity = instructions.buildRemoveLiquidity;
pub const buildSetPause = instructions.buildSetPause;
pub const buildUpdateFee = instructions.buildUpdateFee;
pub const BuildError = instructions.BuildError;

// ============================================================================
// Version Info
// ============================================================================

pub const VERSION = "0.1.0";
pub const ABI_VERSION: u32 = 1;

// ============================================================================
// Tests
// ============================================================================

test {
    // Import all submodules to run their tests
    _ = constants;
    _ = types;
    _ = math;
    _ = accounts;
    _ = instructions;
    _ = pda;
}

test "basic swap simulation" {
    // Test a basic stable swap simulation
    const bal0: u128 = 1_000_000_000_000; // 1M tokens
    const bal1: u128 = 1_000_000_000_000;
    const amp: u128 = 100;
    const fee_bps: u64 = 30; // 0.3%

    const amount_in: u128 = 1_000_000;
    const amount_out = try math.simulateSwap(bal0, bal1, amount_in, amp, fee_bps);

    // Should get slightly less than input due to fees
    try @import("std").testing.expect(amount_out > 0);
    try @import("std").testing.expect(amount_out < amount_in);
}

test "instruction building" {
    var buf: [64]u8 = undefined;

    // Build a swap instruction
    const len = try instructions.buildSwapT0T1(&buf, .{
        .amount_in = 1_000_000,
        .min_out = 990_000,
    });

    // Should be 24 bytes (8 discriminator + 8 amount + 8 min)
    try @import("std").testing.expectEqual(@as(usize, 24), len);
}

test "account type detection" {
    var data: [constants.POOL_SIZE]u8 = .{0} ** constants.POOL_SIZE;

    // Set pool discriminator
    @memcpy(data[0..8], &constants.AccountDiscriminator.POOL);

    const account_type = accounts.detectAccountType(&data);
    try @import("std").testing.expectEqual(accounts.AccountType.Pool, account_type);
}
