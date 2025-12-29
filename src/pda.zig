//! PDA (Program Derived Address) Derivation
//!
//! Utilities for deriving PDAs for AeX402 accounts.
//! Note: Actual PDA derivation requires SHA256 hashing which should use
//! a proper crypto library in production. This module provides the seed
//! construction logic.

const std = @import("std");
const constants = @import("constants.zig");
const types = @import("types.zig");

pub const Pubkey = types.Pubkey;

/// PDA derivation error
pub const PdaError = error{
    /// Seeds too long
    SeedsTooLong,
    /// Invalid bump seed
    InvalidBump,
    /// No valid PDA found
    NoPdaFound,
};

/// Maximum seed length for PDA derivation
pub const MAX_SEED_LEN: usize = 32;

/// Maximum number of seeds
pub const MAX_SEEDS: usize = 16;

/// Maximum total seeds bytes
pub const MAX_SEEDS_BYTES: usize = 32 * 16;

// ============================================================================
// Seed Construction
// ============================================================================

/// Seeds for pool PDA derivation
pub const PoolSeeds = struct {
    /// "pool" prefix
    prefix: []const u8 = "pool",
    /// Token 0 mint pubkey
    mint0: Pubkey,
    /// Token 1 mint pubkey (optional for 2+ token lookup)
    mint1: ?Pubkey = null,
    /// Bump seed
    bump: u8,

    /// Get seeds as slice array for PDA derivation
    pub fn toSlices(self: *const PoolSeeds) [4][]const u8 {
        return .{
            self.prefix,
            &self.mint0,
            if (self.mint1) |m| &m else &.{},
            &.{self.bump},
        };
    }
};

/// Seeds for farm PDA derivation
pub const FarmSeeds = struct {
    prefix: []const u8 = "farm",
    pool: Pubkey,
    bump: u8,

    pub fn toSlices(self: *const FarmSeeds) [3][]const u8 {
        return .{
            self.prefix,
            &self.pool,
            &.{self.bump},
        };
    }
};

/// Seeds for user farm position PDA
pub const UserFarmSeeds = struct {
    prefix: []const u8 = "user_farm",
    farm: Pubkey,
    user: Pubkey,
    bump: u8,

    pub fn toSlices(self: *const UserFarmSeeds) [4][]const u8 {
        return .{
            self.prefix,
            &self.farm,
            &self.user,
            &.{self.bump},
        };
    }
};

/// Seeds for lottery PDA
pub const LotterySeeds = struct {
    prefix: []const u8 = "lottery",
    pool: Pubkey,
    bump: u8,

    pub fn toSlices(self: *const LotterySeeds) [3][]const u8 {
        return .{
            self.prefix,
            &self.pool,
            &.{self.bump},
        };
    }
};

/// Seeds for lottery entry PDA
pub const LotteryEntrySeeds = struct {
    prefix: []const u8 = "lottery_entry",
    lottery: Pubkey,
    user: Pubkey,
    bump: u8,

    pub fn toSlices(self: *const LotteryEntrySeeds) [4][]const u8 {
        return .{
            self.prefix,
            &self.lottery,
            &self.user,
            &.{self.bump},
        };
    }
};

/// Seeds for global virtual pool PDA
pub const GlobalVPoolSeeds = struct {
    prefix: []const u8 = "global_vpool",
    bump: u8,

    pub fn toSlices(self: *const GlobalVPoolSeeds) [2][]const u8 {
        return .{
            self.prefix,
            &.{self.bump},
        };
    }
};

/// Seeds for virtual pool mint PDA
pub const VPoolMintSeeds = struct {
    prefix: []const u8 = "vpmint",
    pool_id: [4]u8, // Little-endian u32
    bump: u8,

    pub fn init(pool_id: u32, bump: u8) VPoolMintSeeds {
        var result: VPoolMintSeeds = .{
            .pool_id = undefined,
            .bump = bump,
        };
        std.mem.writeInt(u32, &result.pool_id, pool_id, .little);
        return result;
    }

    pub fn toSlices(self: *const VPoolMintSeeds) [3][]const u8 {
        return .{
            self.prefix,
            &self.pool_id,
            &.{self.bump},
        };
    }
};

/// Seeds for virtual pool claim PDA
pub const VPoolClaimSeeds = struct {
    prefix: []const u8 = "vpclaim",
    pool_id: [4]u8,
    wallet: Pubkey,
    bump: u8,

    pub fn init(pool_id: u32, wallet: Pubkey, bump: u8) VPoolClaimSeeds {
        var result: VPoolClaimSeeds = .{
            .pool_id = undefined,
            .wallet = wallet,
            .bump = bump,
        };
        std.mem.writeInt(u32, &result.pool_id, pool_id, .little);
        return result;
    }

    pub fn toSlices(self: *const VPoolClaimSeeds) [4][]const u8 {
        return .{
            self.prefix,
            &self.pool_id,
            &self.wallet,
            &.{self.bump},
        };
    }
};

/// Seeds for farming state PDA
pub const FarmingStateSeeds = struct {
    prefix: []const u8 = "farmstate",
    amm_pool: Pubkey,
    bump: u8,

    pub fn toSlices(self: *const FarmingStateSeeds) [3][]const u8 {
        return .{
            self.prefix,
            &self.amm_pool,
            &.{self.bump},
        };
    }
};

// ============================================================================
// PDA Address Computation (Placeholder)
// ============================================================================

/// PDA computation result
pub const PdaResult = struct {
    /// The derived address
    address: Pubkey,
    /// The bump seed used
    bump: u8,
};

/// Compute PDA from seeds (placeholder - requires SHA256 implementation)
/// In production, use a proper crypto library for the actual computation.
///
/// The Solana PDA derivation algorithm:
/// 1. Concatenate: seeds + [bump] + program_id + "ProgramDerivedAddress"
/// 2. SHA256 hash the concatenation
/// 3. Check if result is off the ed25519 curve
/// 4. If on curve, decrement bump and retry
/// 5. Return (hash, bump) when off curve
pub fn computePda(
    seeds: []const []const u8,
    program_id: Pubkey,
) PdaError!PdaResult {
    _ = seeds;
    _ = program_id;

    // Placeholder implementation
    // In production, implement actual SHA256-based PDA derivation
    return PdaError.NoPdaFound;
}

/// Try to find PDA starting from bump 255
pub fn findPda(
    seeds: []const []const u8,
    program_id: Pubkey,
) PdaError!PdaResult {
    _ = seeds;
    _ = program_id;

    // Placeholder - iterate bump from 255 down to 0
    return PdaError.NoPdaFound;
}

// ============================================================================
// Convenience Functions
// ============================================================================

/// Construct pool PDA seeds (without computing address)
pub fn poolPdaSeeds(mint0: Pubkey, mint1: Pubkey, bump: u8) PoolSeeds {
    return .{
        .mint0 = mint0,
        .mint1 = mint1,
        .bump = bump,
    };
}

/// Construct farm PDA seeds
pub fn farmPdaSeeds(pool: Pubkey, bump: u8) FarmSeeds {
    return .{
        .pool = pool,
        .bump = bump,
    };
}

/// Construct user farm PDA seeds
pub fn userFarmPdaSeeds(farm: Pubkey, user: Pubkey, bump: u8) UserFarmSeeds {
    return .{
        .farm = farm,
        .user = user,
        .bump = bump,
    };
}

/// Construct lottery PDA seeds
pub fn lotteryPdaSeeds(pool: Pubkey, bump: u8) LotterySeeds {
    return .{
        .pool = pool,
        .bump = bump,
    };
}

/// Construct lottery entry PDA seeds
pub fn lotteryEntryPdaSeeds(lottery: Pubkey, user: Pubkey, bump: u8) LotteryEntrySeeds {
    return .{
        .lottery = lottery,
        .user = user,
        .bump = bump,
    };
}

/// Construct global vpool PDA seeds
pub fn globalVPoolPdaSeeds(bump: u8) GlobalVPoolSeeds {
    return .{
        .bump = bump,
    };
}

/// Construct vpool mint PDA seeds
pub fn vpoolMintPdaSeeds(pool_id: u32, bump: u8) VPoolMintSeeds {
    return VPoolMintSeeds.init(pool_id, bump);
}

/// Construct vpool claim PDA seeds
pub fn vpoolClaimPdaSeeds(pool_id: u32, wallet: Pubkey, bump: u8) VPoolClaimSeeds {
    return VPoolClaimSeeds.init(pool_id, wallet, bump);
}

// ============================================================================
// Seed Validation
// ============================================================================

/// Validate that seeds don't exceed maximum lengths
pub fn validateSeeds(seeds: []const []const u8) PdaError!void {
    if (seeds.len > MAX_SEEDS) {
        return PdaError.SeedsTooLong;
    }

    var total_len: usize = 0;
    for (seeds) |seed| {
        if (seed.len > MAX_SEED_LEN) {
            return PdaError.SeedsTooLong;
        }
        total_len += seed.len;
    }

    if (total_len > MAX_SEEDS_BYTES) {
        return PdaError.SeedsTooLong;
    }
}

// ============================================================================
// Tests
// ============================================================================

test "PoolSeeds construction" {
    const mint0 = [_]u8{1} ** 32;
    const mint1 = [_]u8{2} ** 32;

    const seeds = poolPdaSeeds(mint0, mint1, 255);
    try std.testing.expectEqualStrings("pool", seeds.prefix);
    try std.testing.expectEqual(@as(u8, 255), seeds.bump);
}

test "VPoolMintSeeds pool_id encoding" {
    const seeds = VPoolMintSeeds.init(0x12345678, 254);
    try std.testing.expectEqual(@as(u8, 0x78), seeds.pool_id[0]);
    try std.testing.expectEqual(@as(u8, 0x56), seeds.pool_id[1]);
    try std.testing.expectEqual(@as(u8, 0x34), seeds.pool_id[2]);
    try std.testing.expectEqual(@as(u8, 0x12), seeds.pool_id[3]);
}

test "validateSeeds" {
    const valid_seeds: [2][]const u8 = .{ "pool", &([_]u8{1} ** 32) };
    try validateSeeds(&valid_seeds);

    // Too many seeds
    const too_many: [17][]const u8 = .{""} ** 17;
    try std.testing.expectError(PdaError.SeedsTooLong, validateSeeds(&too_many));
}
