//! Basic AeX402 SDK Usage Example
//!
//! This example demonstrates:
//! - Building instruction data
//! - Simulating swaps off-chain
//! - Parsing account data
//! - Working with PDAs

const std = @import("std");
const aex402 = @import("aex402");

pub fn main() !void {
    const print = std.debug.print;

    print("AeX402 Zig SDK v{s}\n", .{aex402.VERSION});
    print("Program ID: {s}\n\n", .{aex402.PROGRAM_ID_STR});

    // =========================================================================
    // Example 1: Simulating a Swap
    // =========================================================================
    print("=== Swap Simulation ===\n", .{});

    const bal0: u128 = 1_000_000_000_000; // 1M tokens (scaled by 1e6)
    const bal1: u128 = 1_000_000_000_000;
    const amp: u128 = 100; // Stable swap amplification
    const fee_bps: u64 = 30; // 0.3% fee

    const amount_in: u128 = 10_000_000; // 10 tokens
    const amount_out = aex402.simulateSwap(bal0, bal1, amount_in, amp, fee_bps) catch |err| {
        print("Swap simulation failed: {}\n", .{err});
        return;
    };

    print("Input:  {} tokens\n", .{amount_in});
    print("Output: {} tokens\n", .{amount_out});
    print("Fee:    {}bps (0.{}%)\n", .{ fee_bps, fee_bps });

    // Calculate price impact
    const impact_bps = aex402.calcPriceImpactBps(bal0, bal1, amount_in, amp, fee_bps) catch 0;
    print("Price Impact: {}bps (0.{}%)\n\n", .{ impact_bps, impact_bps });

    // =========================================================================
    // Example 2: Building Instruction Data
    // =========================================================================
    print("=== Instruction Building ===\n", .{});

    var swap_buf: [64]u8 = undefined;
    const min_out_u128 = aex402.calcMinOutput(amount_out, 100); // 1% slippage
    const swap_len = aex402.instructions.buildSwapT0T1(&swap_buf, .{
        .amount_in = @truncate(amount_in), // u128 -> u64 for instruction
        .min_out = @truncate(min_out_u128),
    }) catch |err| {
        print("Failed to build instruction: {}\n", .{err});
        return;
    };

    print("SwapT0T1 instruction: {} bytes\n", .{swap_len});
    print("Discriminator: ", .{});
    for (swap_buf[0..8]) |b| {
        print("{x:0>2}", .{b});
    }
    print("\n\n", .{});

    // =========================================================================
    // Example 3: Add Liquidity Calculation
    // =========================================================================
    print("=== Add Liquidity ===\n", .{});

    const deposit0: u128 = 100_000_000; // 100 tokens
    const deposit1: u128 = 100_000_000;
    const current_supply: u128 = 1_000_000_000_000; // Existing LP supply

    const lp_tokens = aex402.calcLpTokens(
        deposit0,
        deposit1,
        bal0,
        bal1,
        current_supply,
        amp,
    ) catch |err| {
        print("LP calculation failed: {}\n", .{err});
        return;
    };

    print("Depositing: {} token0, {} token1\n", .{ deposit0, deposit1 });
    print("LP tokens received: {}\n\n", .{lp_tokens});

    // =========================================================================
    // Example 4: Remove Liquidity Calculation
    // =========================================================================
    print("=== Remove Liquidity ===\n", .{});

    const lp_burn: u128 = 50_000_000;
    const withdrawal = aex402.calcWithdraw(lp_burn, bal0, bal1, current_supply) catch |err| {
        print("Withdrawal calculation failed: {}\n", .{err});
        return;
    };

    print("Burning: {} LP tokens\n", .{lp_burn});
    print("Receive: {} token0, {} token1\n\n", .{ withdrawal.amount0, withdrawal.amount1 });

    // =========================================================================
    // Example 5: Amp Ramping
    // =========================================================================
    print("=== Amp Ramping ===\n", .{});

    const start_amp: u64 = 100;
    const target_amp: u64 = 200;
    const ramp_start: i64 = 1700000000;
    const ramp_end: i64 = 1700086400; // 24 hours later

    // Midpoint
    const now: i64 = 1700043200; // 12 hours in
    const current_amp = aex402.getCurrentAmp(start_amp, target_amp, ramp_start, ramp_end, now);

    print("Start amp: {}\n", .{start_amp});
    print("Target amp: {}\n", .{target_amp});
    print("Current amp (50% through): {}\n\n", .{current_amp});

    // =========================================================================
    // Example 6: Error Handling
    // =========================================================================
    print("=== Error Codes ===\n", .{});

    const errors = [_]aex402.AeX402Error{
        .Paused,
        .SlippageExceeded,
        .InsufficientLiquidity,
        .CircuitBreaker,
    };

    for (errors) |err| {
        print("Error {}: {s}\n", .{ @intFromEnum(err), err.message() });
    }

    print("\n=== Done ===\n", .{});
}

test "example runs without errors" {
    // This test ensures the example code compiles and basic operations work
    const bal0: u128 = 1_000_000_000_000;
    const bal1: u128 = 1_000_000_000_000;
    const amp: u128 = 100;
    const fee_bps: u64 = 30;
    const amount_in: u128 = 10_000_000;

    const amount_out = try aex402.simulateSwap(bal0, bal1, amount_in, amp, fee_bps);
    try std.testing.expect(amount_out > 0);
}
