//! AeX402 AMM Constants
//!
//! This module contains all program constants including the program ID,
//! instruction discriminators, account discriminators, and error codes.

const std = @import("std");

// ============================================================================
// Program ID
// ============================================================================

/// Program ID for the AeX402 AMM on Solana Devnet
pub const PROGRAM_ID: [32]u8 = .{
    0x1f, 0x9b, 0x75, 0x15, 0xf5, 0x8f, 0x4e, 0x27,
    0x0c, 0x1d, 0x4c, 0x6a, 0x61, 0x51, 0x9c, 0x6e,
    0x2b, 0x3f, 0x7e, 0x8d, 0x5c, 0x4a, 0x3b, 0x2a,
    0x1e, 0x0f, 0x9d, 0x8c, 0x7b, 0x6a, 0x59, 0x48,
};

/// Program ID as base58 string
pub const PROGRAM_ID_STR = "3AMM53MsJZy2Jvf7PeHHga3bsGjWV4TSaYz29WUtcdje";

// ============================================================================
// Token Programs
// ============================================================================

/// SPL Token Program ID
pub const TOKEN_PROGRAM_ID: [32]u8 = .{
    0x06, 0xdd, 0xf6, 0xe1, 0xd7, 0x65, 0xa1, 0x93,
    0xd9, 0xcb, 0xe1, 0x46, 0xce, 0xeb, 0x79, 0xac,
    0x1c, 0xb4, 0x85, 0xed, 0x5f, 0x5b, 0x37, 0x91,
    0x3a, 0x8c, 0xf5, 0x85, 0x7e, 0xff, 0x00, 0xa9,
};

/// Token-2022 Program ID
pub const TOKEN_2022_PROGRAM_ID: [32]u8 = .{
    0x06, 0xdd, 0xf6, 0xe1, 0xd7, 0x65, 0xa1, 0x93,
    0xd9, 0xcb, 0xe1, 0x46, 0xce, 0xeb, 0x79, 0xac,
    0x1c, 0xb4, 0x85, 0xed, 0x5f, 0x5b, 0x37, 0x91,
    0x3a, 0x8c, 0xf5, 0x85, 0x7e, 0xff, 0x00, 0xaa,
};

/// System Program ID
pub const SYSTEM_PROGRAM_ID: [32]u8 = .{0} ** 32;

// ============================================================================
// Pool Constants
// ============================================================================

pub const MIN_AMP: u64 = 1;
pub const MAX_AMP: u64 = 100_000;
pub const DEFAULT_FEE_BPS: u64 = 30;
pub const ADMIN_FEE_PCT: u64 = 50;
pub const MIN_SWAP: u64 = 100_000;
pub const MIN_DEPOSIT: u64 = 100_000_000;
pub const MIN_LIQ: u64 = 1000;
pub const MAX_SLIP: u64 = 1000;
pub const NEWTON_ITERATIONS: u32 = 255;
pub const RAMP_MIN_DURATION: i64 = 86400; // 1 day
pub const COMMIT_DELAY: i64 = 3600; // 1 hour
pub const MIGRATION_FEE_BPS: u64 = 1337;
pub const MAX_TOKENS: usize = 8;

// Account sizes
pub const POOL_SIZE: usize = 1024;
pub const NPOOL_SIZE: usize = 2048;

// ============================================================================
// Analytics Constants
// ============================================================================

pub const BLOOM_SIZE: usize = 128;
pub const OHLCV_24H: usize = 24;
pub const OHLCV_7D: usize = 7;
pub const SLOTS_PER_HOUR: u64 = 9000;
pub const SLOTS_PER_DAY: u64 = 216000;

// ============================================================================
// Scaling Factors
// ============================================================================

pub const PRICE_SCALE: u64 = 1_000_000; // 1e6
pub const VOLUME_SCALE: u64 = 1_000_000_000; // 1e9
pub const FEE_SCALE: u128 = 1_000_000_000_000; // 1e12
pub const BPS_SCALE: u64 = 10_000;

// ============================================================================
// Instruction Discriminators (little-endian u64)
// ============================================================================

/// Instruction discriminators as little-endian u64 values
pub const Discriminator = struct {
    // Pool creation
    pub const CREATEPOOL: [8]u8 = .{ 0xf9, 0xe3, 0xa7, 0xc8, 0xd1, 0xe4, 0xb9, 0xf2 };
    pub const CREATEPN: [8]u8 = .{ 0x1b, 0x7c, 0xc5, 0xe5, 0xbc, 0x33, 0x9c, 0x27 };
    pub const INITT0V: [8]u8 = .{ 0x9f, 0x4a, 0x3e, 0x0f, 0x0d, 0x3b, 0x8c, 0x5e };
    pub const INITT1V: [8]u8 = .{ 0x8a, 0x5e, 0x2d, 0x3b, 0x1c, 0x9f, 0x4e, 0x7a };
    pub const INITLPM: [8]u8 = .{ 0xf2, 0xe7, 0xb8, 0xc5, 0xa3, 0xe9, 0xd1, 0xf4 };

    // Swaps
    pub const SWAP: [8]u8 = .{ 0xc8, 0x87, 0x75, 0xe1, 0x91, 0x9e, 0xc6, 0x82 };
    pub const SWAPT0T1: [8]u8 = .{ 0x2a, 0x4e, 0xf1, 0xe0, 0xb7, 0xf2, 0x2a, 0x64 };
    pub const SWAPT1T0: [8]u8 = .{ 0xc8, 0xc4, 0x75, 0xac, 0x1b, 0x13, 0x0e, 0x3a };
    pub const SWAPN: [8]u8 = .{ 0xf8, 0xe5, 0xd9, 0xb2, 0xc7, 0xe3, 0xa8, 0xf1 };
    pub const MIGT0T1: [8]u8 = .{ 0xd5, 0xe9, 0xb7, 0xc3, 0xa8, 0xf1, 0xe4, 0xd2 };
    pub const MIGT1T0: [8]u8 = .{ 0xb8, 0x3d, 0x39, 0x26, 0x94, 0x77, 0x88, 0x18 };

    // Liquidity
    pub const ADDLIQ: [8]u8 = .{ 0xa9, 0xe5, 0xd1, 0xb3, 0xf8, 0xc4, 0xe7, 0xa2 };
    pub const ADDLIQ1: [8]u8 = .{ 0xe6, 0x12, 0x2e, 0x3c, 0x4e, 0x8b, 0xc9, 0x51 };
    pub const ADDLIQN: [8]u8 = .{ 0xf6, 0xe4, 0xe9, 0xb1, 0xa8, 0xc2, 0xf7, 0xe3 };
    pub const REMLIQ: [8]u8 = .{ 0x02, 0xf9, 0xc5, 0x75, 0x2c, 0xbc, 0x54, 0x2e };
    pub const REMLIQN: [8]u8 = .{ 0xb4, 0xb1, 0xe9, 0xd7, 0xc5, 0xa2, 0xe8, 0xb3 };

    // Admin
    pub const SETPAUSE: [8]u8 = .{ 0xc9, 0x6e, 0x0d, 0x7e, 0x2b, 0x76, 0x75, 0xe0 };
    pub const UPDFEE: [8]u8 = .{ 0x4a, 0x1f, 0x9d, 0x7c, 0x5b, 0x2e, 0x3a, 0x8f };
    pub const WDRAWFEE: [8]u8 = .{ 0xf8, 0xe7, 0xb1, 0xc8, 0xa2, 0xd3, 0xe5, 0xf9 };
    pub const COMMITAMP: [8]u8 = .{ 0xc4, 0xe2, 0xb8, 0xa5, 0xf7, 0xe3, 0xd9, 0xc1 };
    pub const RAMPAMP: [8]u8 = .{ 0x6a, 0x8e, 0x2d, 0x7b, 0x3f, 0x5e, 0x1c, 0x9a };
    pub const STOPRAMP: [8]u8 = .{ 0x53, 0x10, 0xa2, 0x15, 0xbb, 0x27, 0x94, 0x3c };
    pub const INITAUTH: [8]u8 = .{ 0xf4, 0xf8, 0xe1, 0xb3, 0xc9, 0xa7, 0xe2, 0xf5 };
    pub const COMPLAUTH: [8]u8 = .{ 0xf5, 0xe1, 0xe9, 0xb7, 0xa4, 0xd2, 0xe8, 0xf6 };
    pub const CANCELAUTH: [8]u8 = .{ 0xf6, 0xe8, 0xb2, 0xd5, 0xc1, 0xa9, 0xe3, 0xf7 };

    // Farming
    pub const CREATEFARM: [8]u8 = .{ 0x5c, 0x5d, 0x1a, 0x2f, 0x8e, 0x0c, 0x7b, 0x6d };
    pub const STAKELP: [8]u8 = .{ 0xf7, 0xe2, 0xb9, 0xb3, 0xa7, 0xe1, 0xd4, 0xf8 };
    pub const UNSTAKELP: [8]u8 = .{ 0xbc, 0xf8, 0x34, 0x4e, 0x65, 0xbf, 0x66, 0x41 };
    pub const CLAIMFARM: [8]u8 = .{ 0x9b, 0xec, 0xd6, 0xe0, 0xb7, 0x62, 0x75, 0x07 };
    pub const LOCKLP: [8]u8 = .{ 0xec, 0x8c, 0x02, 0x5f, 0x01, 0x83, 0xfb, 0xfe };
    pub const CLAIMULP: [8]u8 = .{ 0x1e, 0x8b, 0xe8, 0x5c, 0xf4, 0x93, 0x85, 0xca };

    // Lottery
    pub const CREATELOT: [8]u8 = .{ 0x3c, 0x79, 0x72, 0x65, 0x74, 0x74, 0x6f, 0x6c };
    pub const ENTERLOT: [8]u8 = .{ 0xfc, 0x48, 0xef, 0x4e, 0x3a, 0x38, 0x95, 0xe7 };
    pub const DRAWLOT: [8]u8 = .{ 0x11, 0xbc, 0x7c, 0x4d, 0x5a, 0x22, 0x61, 0x13 };
    pub const CLAIMLOT: [8]u8 = .{ 0xf4, 0x3c, 0x9f, 0x15, 0x3f, 0x5e, 0x7b, 0x7e };

    // Registry
    pub const INITREG: [8]u8 = .{ 0x18, 0x07, 0x60, 0xf5, 0xd4, 0xc3, 0xb2, 0xa1 };
    pub const REGPOOL: [8]u8 = .{ 0x29, 0x18, 0x07, 0xf6, 0xe5, 0xd4, 0xc3, 0xb2 };
    pub const UNREGPOOL: [8]u8 = .{ 0x30, 0x29, 0x18, 0x07, 0xf6, 0xe5, 0xd4, 0xc3 };

    // Oracle/TWAP
    pub const GETTWAP: [8]u8 = .{ 0x01, 0x74, 0x65, 0x67, 0x61, 0x70, 0x77, 0x74 };

    // Circuit Breaker
    pub const SETCB: [8]u8 = .{ 0x01, 0xcb, 0x01, 0xcb, 0x01, 0xcb, 0x01, 0xcb };
    pub const RESETCB: [8]u8 = .{ 0x02, 0xcb, 0x02, 0xcb, 0x02, 0xcb, 0x02, 0xcb };

    // Rate Limiting
    pub const SETRL: [8]u8 = .{ 0x6c, 0x72, 0x01, 0x6c, 0x72, 0x01, 0x6c, 0x72 };

    // Oracle Config
    pub const SETORACLE: [8]u8 = .{ 0x04, 0x03, 0x02, 0x01, 0x6c, 0x63, 0x72, 0x6f };

    // Governance
    pub const GOVPROP: [8]u8 = .{ 0x00, 0x70, 0x6f, 0x72, 0x70, 0x76, 0x6f, 0x67 };
    pub const GOVVOTE: [8]u8 = .{ 0x00, 0x65, 0x74, 0x6f, 0x76, 0x76, 0x6f, 0x67 };
    pub const GOVEXEC: [8]u8 = .{ 0x63, 0x65, 0x78, 0x65, 0x76, 0x6f, 0x67, 0x00 };
    pub const GOVCNCL: [8]u8 = .{ 0x6c, 0x63, 0x6e, 0x63, 0x76, 0x6f, 0x67, 0x00 };

    // Orderbook
    pub const INITBOOK: [8]u8 = .{ 0x6b, 0x6f, 0x6f, 0x62, 0x74, 0x69, 0x6e, 0x69 };
    pub const PLACEORD: [8]u8 = .{ 0x64, 0x72, 0x6f, 0x65, 0x63, 0x61, 0x6c, 0x70 };
    pub const CANCELORD: [8]u8 = .{ 0x72, 0x6f, 0x6c, 0x65, 0x63, 0x6e, 0x61, 0x63 };
    pub const FILLORD: [8]u8 = .{ 0x65, 0x64, 0x72, 0x6f, 0x6c, 0x6c, 0x69, 0x66 };

    // Concentrated Liquidity
    pub const INITCLPL: [8]u8 = .{ 0x01, 0x01, 0x6c, 0x6f, 0x6f, 0x70, 0x6c, 0x63 };
    pub const CLMINT: [8]u8 = .{ 0x01, 0x01, 0x74, 0x6e, 0x69, 0x6d, 0x6c, 0x63 };
    pub const CLBURN: [8]u8 = .{ 0x01, 0x01, 0x6e, 0x72, 0x75, 0x62, 0x6c, 0x63 };
    pub const CLCOLLECT: [8]u8 = .{ 0x63, 0x65, 0x6c, 0x6c, 0x6f, 0x63, 0x6c, 0x63 };
    pub const CLSWAP: [8]u8 = .{ 0x01, 0x01, 0x70, 0x61, 0x77, 0x73, 0x6c, 0x63 };

    // Flash Loans
    pub const FLASHLOAN: [8]u8 = .{ 0x61, 0x6f, 0x6c, 0x68, 0x73, 0x61, 0x6c, 0x66 };
    pub const FLASHREPY: [8]u8 = .{ 0x70, 0x65, 0x72, 0x68, 0x73, 0x61, 0x6c, 0x66 };

    // Multi-hop
    pub const MULTIHOP: [8]u8 = .{ 0x70, 0x6f, 0x68, 0x69, 0x74, 0x6c, 0x75, 0x6d };

    // ML Brain
    pub const INITML: [8]u8 = .{ 0x72, 0x62, 0x6c, 0x6d, 0x74, 0x69, 0x6e, 0x69 };
    pub const CFGML: [8]u8 = .{ 0x61, 0x72, 0x62, 0x6c, 0x6d, 0x67, 0x66, 0x63 };
    pub const TRAINML: [8]u8 = .{ 0x00, 0x6c, 0x6d, 0x6e, 0x69, 0x61, 0x72, 0x74 };
    pub const APPLYML: [8]u8 = .{ 0x00, 0x6c, 0x6d, 0x79, 0x6c, 0x70, 0x70, 0x61 };
    pub const LOGML: [8]u8 = .{ 0x61, 0x74, 0x73, 0x6c, 0x6d, 0x67, 0x6f, 0x6c };

    // Transfer Hook
    pub const TH_EXEC: [8]u8 = .{ 0x69, 0x25, 0x65, 0xc5, 0x4b, 0xfb, 0x66, 0x1a };
    pub const TH_INIT: [8]u8 = .{ 0x2b, 0x22, 0x0d, 0x31, 0xa7, 0x58, 0xeb, 0xeb };

    // Virtual Pool
    pub const INITGLOBAL: [8]u8 = .{ 0x62, 0x6f, 0x6c, 0x67, 0x74, 0x69, 0x6e, 0x69 };
    pub const VPCREATE: [8]u8 = .{ 0x65, 0x74, 0x61, 0x65, 0x72, 0x63, 0x70, 0x76 };
    pub const VPBUY: [8]u8 = .{ 0x00, 0x00, 0x00, 0x79, 0x75, 0x62, 0x70, 0x76 };
    pub const VPSELL: [8]u8 = .{ 0x00, 0x00, 0x6c, 0x6c, 0x65, 0x73, 0x70, 0x76 };
    pub const VPFLUSH: [8]u8 = .{ 0x00, 0x68, 0x73, 0x75, 0x6c, 0x66, 0x70, 0x76 };
    pub const VPGRAD: [8]u8 = .{ 0x00, 0x00, 0x64, 0x61, 0x72, 0x67, 0x70, 0x76 };
    pub const VPCLAIM: [8]u8 = .{ 0x00, 0x6d, 0x69, 0x61, 0x6c, 0x63, 0x70, 0x76 };
    pub const CLAIMCRT: [8]u8 = .{ 0x74, 0x72, 0x63, 0x6d, 0x69, 0x61, 0x6c, 0x63 };
};

// ============================================================================
// Account Discriminators
// ============================================================================

/// Account discriminators (8-byte ASCII magic strings)
pub const AccountDiscriminator = struct {
    pub const POOL: [8]u8 = "POOLSWAP".*;
    pub const NPOOL: [8]u8 = "NPOOLSWA".*;
    pub const FARM: [8]u8 = "FARMSWAP".*;
    pub const UFARM: [8]u8 = "UFARMSWA".*;
    pub const LOTTERY: [8]u8 = "LOTTERY!".*;
    pub const LOTENTRY: [8]u8 = "LOTENTRY".*;
    pub const REGISTRY: [8]u8 = "REGISTRY".*;
    pub const MLBRAIN: [8]u8 = "MLBRAIN!".*;
    pub const CLPOOL: [8]u8 = "CLPOOL!!".*;
    pub const CLPOS: [8]u8 = "CLPOSIT!".*;
    pub const BOOK: [8]u8 = "ORDERBOK".*;
    pub const AIFEE: [8]u8 = "AIFEE!!!".*;
    pub const THMETA: [8]u8 = "THMETA!!".*;
    pub const GOVPROP: [8]u8 = "GOVPROP!".*;
    pub const GOVVOTE: [8]u8 = "GOVVOTE!".*;
    pub const GPOOLS: [8]u8 = "GPVOOLS!".*;
    pub const VPCLAIM: [8]u8 = "VPCLAIM!".*;
    pub const FARMSTATE: [8]u8 = "FARMSTAT".*;
    pub const PCONFIG: [8]u8 = "PCONFIG!".*;
};

// ============================================================================
// Error Codes
// ============================================================================

/// AeX402 error codes matching the C program
pub const AeX402Error = enum(u32) {
    Paused = 6000,
    InvalidAmp = 6001,
    MathOverflow = 6002,
    ZeroAmount = 6003,
    SlippageExceeded = 6004,
    InvalidInvariant = 6005,
    InsufficientLiquidity = 6006,
    VaultMismatch = 6007,
    Expired = 6008,
    AlreadyInitialized = 6009,
    Unauthorized = 6010,
    RampConstraint = 6011,
    Locked = 6012,
    FarmingError = 6013,
    InvalidOwner = 6014,
    InvalidDiscriminator = 6015,
    CpiFailed = 6016,
    Full = 6017,
    CircuitBreaker = 6018,
    OracleError = 6019,
    RateLimit = 6020,
    GovernanceError = 6021,
    OrderError = 6022,
    TickError = 6023,
    RangeError = 6024,
    FlashError = 6025,
    Cooldown = 6026,
    MevProtection = 6027,
    StaleData = 6028,
    BiasError = 6029,
    DurationError = 6030,

    pub fn message(self: AeX402Error) []const u8 {
        return switch (self) {
            .Paused => "Pool is paused",
            .InvalidAmp => "Invalid amplification coefficient",
            .MathOverflow => "Math overflow",
            .ZeroAmount => "Zero amount",
            .SlippageExceeded => "Slippage exceeded",
            .InvalidInvariant => "Invalid invariant or PDA mismatch",
            .InsufficientLiquidity => "Insufficient liquidity",
            .VaultMismatch => "Vault mismatch",
            .Expired => "Expired or ended",
            .AlreadyInitialized => "Already initialized",
            .Unauthorized => "Unauthorized",
            .RampConstraint => "Ramp constraint violated",
            .Locked => "Tokens are locked",
            .FarmingError => "Farming error",
            .InvalidOwner => "Invalid account owner",
            .InvalidDiscriminator => "Invalid account discriminator",
            .CpiFailed => "CPI call failed",
            .Full => "Orderbook/registry is full",
            .CircuitBreaker => "Circuit breaker triggered",
            .OracleError => "Oracle price validation failed",
            .RateLimit => "Rate limit exceeded",
            .GovernanceError => "Governance error",
            .OrderError => "Orderbook error",
            .TickError => "Invalid tick",
            .RangeError => "Invalid price range",
            .FlashError => "Flash loan error",
            .Cooldown => "Cooldown period not elapsed",
            .MevProtection => "MEV protection triggered",
            .StaleData => "Stale data",
            .BiasError => "ML bias error",
            .DurationError => "Invalid duration",
        };
    }

    pub fn fromCode(code: u32) ?AeX402Error {
        return std.meta.intToEnum(AeX402Error, code) catch null;
    }
};

// ============================================================================
// TWAP Windows
// ============================================================================

pub const TwapWindow = enum(u8) {
    Hour1 = 0,
    Hour4 = 1,
    Hour24 = 2,
    Day7 = 3,
};

// ============================================================================
// Circuit Breaker Constants
// ============================================================================

pub const CB_PRICE_DEV_BPS: u64 = 1000; // 10% deviation triggers
pub const CB_VOLUME_MULT: u64 = 10; // Volume > 10x avg triggers
pub const CB_COOLDOWN_SLOTS: u64 = 9000; // ~1 hour
pub const CB_AUTO_RESUME_SLOTS: u64 = 54000; // 6 hours

// ============================================================================
// Rate Limiting Constants
// ============================================================================

pub const RL_SLOTS_PER_EPOCH: u64 = 750; // ~5 minute epochs

// ============================================================================
// Governance Constants
// ============================================================================

pub const GOV_VOTE_SLOTS: u64 = 518400; // ~3 days
pub const GOV_TIMELOCK_SLOTS: u64 = 172800; // ~1 day
pub const GOV_QUORUM_BPS: u64 = 1000; // 10%
pub const GOV_THRESHOLD_BPS: u64 = 5000; // 50%

// ============================================================================
// ML Brain Constants
// ============================================================================

pub const ML_GAMMA: u32 = 900; // 0.9 scaled by 1000
pub const ML_ALPHA: u32 = 100; // 0.1 scaled by 1000
pub const ML_EPSILON: u32 = 100; // 0.1 scaled by 1000
pub const ML_NUM_STATES: usize = 27; // 3^3 states
pub const ML_NUM_ACTIONS: usize = 9;
pub const ML_OBS_MAX: usize = 200;

// ============================================================================
// Virtual Pool Constants
// ============================================================================

pub const VP_SCALE: u64 = 1_000_000_000; // 1e9
pub const VP_MIN_BUY: u64 = 1_000_000; // 0.001 SOL
pub const VP_MIN_SELL: u64 = 1;
pub const VP_FEE_BPS: u64 = 100; // 1%
pub const VP_SLOT_SIZE: usize = 10240; // 10KB
pub const VP_MAX_SLOTS: usize = 1024;
pub const VP_HEADER_SIZE: usize = 64;
pub const VP_SLOT_HEADER_SIZE: usize = 440;
pub const VP_MAX_HOLDERS: usize = 1400;

// ============================================================================
// Tests
// ============================================================================

test "discriminator byte order" {
    // Test that CREATEPOOL discriminator matches expected value
    const expected: u64 = 0xf2b9e4d1c8a7e3f9;
    const actual = std.mem.readInt(u64, &Discriminator.CREATEPOOL, .little);
    try std.testing.expectEqual(expected, actual);
}

test "account discriminator strings" {
    try std.testing.expectEqualStrings("POOLSWAP", &AccountDiscriminator.POOL);
    try std.testing.expectEqualStrings("NPOOLSWA", &AccountDiscriminator.NPOOL);
}

test "error code mapping" {
    const err = AeX402Error.fromCode(6000);
    try std.testing.expect(err != null);
    try std.testing.expectEqual(AeX402Error.Paused, err.?);
}
