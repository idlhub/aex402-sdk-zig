//! AeX402 StableSwap Math
//!
//! Off-chain simulation of the AeX402 stable swap curve using Newton's method.
//! All calculations use u128 for precision to match the on-chain implementation.

const std = @import("std");
const constants = @import("constants.zig");

/// Math error types
pub const MathError = error{
    /// Newton's method failed to converge
    ConvergenceFailed,
    /// Division by zero
    DivisionByZero,
    /// Overflow in calculation
    Overflow,
    /// Invalid input
    InvalidInput,
};

// ============================================================================
// Core Stable Swap Math
// ============================================================================

/// Calculate invariant D for a 2-token pool using Newton's method
/// D = sum(balances) when amp is very high (constant sum)
/// D = prod(balances)^(1/n) when amp = 1 (constant product)
///
/// Uses the equation: D^(n+1) / (n^n * prod(x_i)) + D = A * n * sum(x_i) + D
/// Rearranged for Newton: D_next = (A*n*S + D_P*n) * D / ((A*n - 1)*D + (n+1)*D_P)
pub fn calcD(x: u128, y: u128, amp: u128) MathError!u128 {
    const s = x + y;
    if (s == 0) return 0;

    var d = s;
    const ann = amp * 4; // A * n^n where n=2

    var i: u32 = 0;
    while (i < constants.NEWTON_ITERATIONS) : (i += 1) {
        // d_p = D^3 / (4 * x * y)
        // Split to avoid overflow: (D/x) * (D/y) * D / 4
        if (x == 0 or y == 0) return MathError.DivisionByZero;

        var d_p = d;
        d_p = d_p * d / (x * 2);
        d_p = d_p * d / (y * 2);

        const d_prev = d;

        // d = (ann * s + d_p * 2) * d / ((ann - 1) * d + 3 * d_p)
        const num = (ann * s + d_p * 2) * d;
        const denom = (ann -| 1) * d + d_p * 3;
        if (denom == 0) return MathError.DivisionByZero;
        d = num / denom;

        // Check convergence (within 1)
        if (d > d_prev) {
            if (d - d_prev <= 1) return d;
        } else {
            if (d_prev - d <= 1) return d;
        }
    }

    return MathError.ConvergenceFailed;
}

/// Calculate output amount y given new balance x after swap
/// Solves: y^2 + y * (sum - (A*n*D - D) / (A*n)) = D^(n+1) / (n^n * x * A*n)
pub fn calcY(x_new: u128, d: u128, amp: u128) MathError!u128 {
    if (d == 0) return 0;
    const ann = amp * 4;
    if (ann == 0) return MathError.InvalidInput;

    // c = D^3 / (4 * x_new * ann)
    if (x_new == 0) return MathError.DivisionByZero;
    var c = d * d / (x_new * 2);
    c = c * d / (ann * 2);

    // b = x_new + D / ann
    const b = x_new + d / ann;

    var y = d;

    var i: u32 = 0;
    while (i < constants.NEWTON_ITERATIONS) : (i += 1) {
        const y_prev = y;

        // y = (y^2 + c) / (2y + b - D)
        const num = y * y + c;
        const denom = 2 * y + b -| d;
        if (denom == 0) return MathError.DivisionByZero;
        y = num / denom;

        // Check convergence
        if (y > y_prev) {
            if (y - y_prev <= 1) return y;
        } else {
            if (y_prev - y <= 1) return y;
        }
    }

    return MathError.ConvergenceFailed;
}

/// Simulate a swap and return output amount
pub fn simulateSwap(
    bal_in: u128,
    bal_out: u128,
    amount_in: u128,
    amp: u128,
    fee_bps: u64,
) MathError!u128 {
    const d = try calcD(bal_in, bal_out, amp);

    const new_bal_in = bal_in + amount_in;
    const new_bal_out = try calcY(new_bal_in, d, amp);

    if (new_bal_out >= bal_out) return 0;
    var amount_out = bal_out - new_bal_out;

    // Apply fee
    const fee = amount_out * fee_bps / constants.BPS_SCALE;
    amount_out -= fee;

    return amount_out;
}

/// Simulate swap with slippage check
pub fn simulateSwapWithSlippage(
    bal_in: u128,
    bal_out: u128,
    amount_in: u128,
    amp: u128,
    fee_bps: u64,
    min_out: u128,
) MathError!u128 {
    const amount_out = try simulateSwap(bal_in, bal_out, amount_in, amp, fee_bps);
    if (amount_out < min_out) {
        return MathError.InvalidInput; // Slippage exceeded
    }
    return amount_out;
}

// ============================================================================
// LP Token Math
// ============================================================================

/// Calculate LP tokens received for a deposit
pub fn calcLpTokens(
    amt0: u128,
    amt1: u128,
    bal0: u128,
    bal1: u128,
    lp_supply: u128,
    amp: u128,
) MathError!u128 {
    if (lp_supply == 0) {
        // Initial deposit: LP = sqrt(amt0 * amt1)
        return sqrt(amt0 * amt1);
    }

    const d0 = try calcD(bal0, bal1, amp);
    const d1 = try calcD(bal0 + amt0, bal1 + amt1, amp);

    if (d0 == 0) return MathError.DivisionByZero;
    if (d1 <= d0) return 0;

    // LP tokens = lp_supply * (d1 - d0) / d0
    return lp_supply * (d1 - d0) / d0;
}

/// Calculate tokens received for LP burn
pub fn calcWithdraw(
    lp_amount: u128,
    bal0: u128,
    bal1: u128,
    lp_supply: u128,
) MathError!struct { amount0: u128, amount1: u128 } {
    if (lp_supply == 0) return MathError.DivisionByZero;

    return .{
        .amount0 = bal0 * lp_amount / lp_supply,
        .amount1 = bal1 * lp_amount / lp_supply,
    };
}

// ============================================================================
// Amp Ramping
// ============================================================================

/// Calculate current amp during ramping period
pub fn getCurrentAmp(
    amp: u64,
    target_amp: u64,
    ramp_start: i64,
    ramp_end: i64,
    now: i64,
) u64 {
    // After ramp period
    if (now >= ramp_end or ramp_end == ramp_start) {
        return target_amp;
    }

    // Before ramp period
    if (now <= ramp_start) {
        return amp;
    }

    const elapsed: u64 = @intCast(now - ramp_start);
    const duration: u64 = @intCast(ramp_end - ramp_start);

    if (target_amp > amp) {
        const diff = target_amp - amp;
        return amp + diff * elapsed / duration;
    } else {
        const diff = amp - target_amp;
        return amp - diff * elapsed / duration;
    }
}

// ============================================================================
// Price and Impact Calculations
// ============================================================================

/// Calculate price impact for a swap (returns basis points)
pub fn calcPriceImpactBps(
    bal_in: u128,
    bal_out: u128,
    amount_in: u128,
    amp: u128,
    fee_bps: u64,
) MathError!u64 {
    if (amount_in == 0) return 0;

    const amount_out = try simulateSwap(bal_in, bal_out, amount_in, amp, fee_bps);

    // Price impact = 1 - (amount_out / amount_in)
    // In basis points: 10000 - (amount_out * 10000 / amount_in)
    if (amount_out >= amount_in) return 0;
    const ratio = amount_out * constants.BPS_SCALE / amount_in;
    return @intCast(constants.BPS_SCALE - ratio);
}

/// Calculate minimum output with slippage tolerance
pub fn calcMinOutput(expected_output: u128, slippage_bps: u64) u128 {
    return expected_output * (constants.BPS_SCALE - slippage_bps) / constants.BPS_SCALE;
}

/// Calculate virtual price (LP value relative to underlying)
/// Returns price scaled by 1e18
pub fn calcVirtualPrice(
    bal0: u128,
    bal1: u128,
    lp_supply: u128,
    amp: u128,
) MathError!u128 {
    if (lp_supply == 0) return MathError.DivisionByZero;

    const d = try calcD(bal0, bal1, amp);
    const precision: u128 = 1_000_000_000_000_000_000; // 1e18

    return d * precision / lp_supply;
}

/// Check if pool is within acceptable imbalance ratio
pub fn checkImbalance(bal0: u128, bal1: u128, max_ratio: u64) bool {
    if (bal0 == 0 or bal1 == 0) return false;

    const ratio = if (bal0 > bal1)
        bal0 * 100 / bal1
    else
        bal1 * 100 / bal0;

    return ratio <= max_ratio * 100;
}

// ============================================================================
// N-Pool Math (2-8 tokens)
// ============================================================================

/// Calculate invariant D for N-token pool
pub fn calcDN(balances: []const u128, amp: u128) MathError!u128 {
    const n = balances.len;
    if (n < 2 or n > constants.MAX_TOKENS) return MathError.InvalidInput;

    var s: u128 = 0;
    for (balances) |b| {
        s += b;
    }
    if (s == 0) return 0;

    var d = s;

    // ann = A * n^n
    var ann: u128 = amp;
    for (0..n) |_| {
        ann *= @intCast(n);
    }

    var i: u32 = 0;
    while (i < constants.NEWTON_ITERATIONS) : (i += 1) {
        // Calculate D_P = D^(n+1) / (n^n * prod(balances))
        var d_p = d;
        for (balances) |b| {
            if (b == 0) return MathError.DivisionByZero;
            d_p = d_p * d / (b * @as(u128, @intCast(n)));
        }

        const d_prev = d;

        // D = (A*n*S + D_P*n) * D / ((A*n - 1)*D + (n+1)*D_P)
        const num_n: u128 = @intCast(n);
        const num = (ann * s + d_p * num_n) * d;
        const denom = (ann -| 1) * d + d_p * (num_n + 1);
        if (denom == 0) return MathError.DivisionByZero;
        d = num / denom;

        if (d > d_prev) {
            if (d - d_prev <= 1) return d;
        } else {
            if (d_prev - d <= 1) return d;
        }
    }

    return MathError.ConvergenceFailed;
}

/// Calculate output for N-pool swap
pub fn calcYN(
    balances: []const u128,
    d: u128,
    amp: u128,
    out_idx: usize,
) MathError!u128 {
    const n = balances.len;
    if (n < 2 or out_idx >= n) return MathError.InvalidInput;

    // Calculate ann
    var ann: u128 = amp;
    for (0..n) |_| {
        ann *= @intCast(n);
    }

    // s' = sum of all balances except out_idx
    // c = D^(n+1) / (n^n * prod(balances except out_idx) * ann)
    var s_prime: u128 = 0;
    var c = d;
    for (balances, 0..) |b, idx| {
        if (idx != out_idx) {
            s_prime += b;
            if (b == 0) return MathError.DivisionByZero;
            c = c * d / (b * @as(u128, @intCast(n)));
        }
    }
    c = c * d / (ann * @as(u128, @intCast(n)));

    // b = s' + D / ann
    const b = s_prime + d / ann;

    var y = d;
    var i: u32 = 0;
    while (i < constants.NEWTON_ITERATIONS) : (i += 1) {
        const y_prev = y;

        // y = (y^2 + c) / (2y + b - D)
        const num = y * y + c;
        const denom = 2 * y + b -| d;
        if (denom == 0) return MathError.DivisionByZero;
        y = num / denom;

        if (y > y_prev) {
            if (y - y_prev <= 1) return y;
        } else {
            if (y_prev - y <= 1) return y;
        }
    }

    return MathError.ConvergenceFailed;
}

/// Simulate N-pool swap
pub fn simulateSwapN(
    balances: []const u128,
    from_idx: usize,
    to_idx: usize,
    amount_in: u128,
    amp: u128,
    fee_bps: u64,
    allocator: std.mem.Allocator,
) MathError!u128 {
    if (from_idx >= balances.len or to_idx >= balances.len or from_idx == to_idx) {
        return MathError.InvalidInput;
    }

    // Create new balances array with updated input balance
    var new_balances = try allocator.alloc(u128, balances.len);
    defer allocator.free(new_balances);

    @memcpy(new_balances, balances);
    new_balances[from_idx] += amount_in;

    const d = try calcDN(new_balances, amp);
    const new_out = try calcYN(new_balances, d, amp, to_idx);

    if (new_out >= balances[to_idx]) return 0;
    var amount_out = balances[to_idx] - new_out;

    // Apply fee
    const fee = amount_out * fee_bps / constants.BPS_SCALE;
    amount_out -= fee;

    return amount_out;
}

// ============================================================================
// Helper Functions
// ============================================================================

/// Integer square root using Newton's method
pub fn sqrt(n: u128) u128 {
    if (n == 0) return 0;
    if (n <= 3) return 1;

    var x = n;
    var y = (x + 1) / 2;

    while (y < x) {
        x = y;
        y = (x + n / x) / 2;
    }

    return x;
}

/// Safe u128 multiplication checking for overflow
pub fn safeMul(a: u128, b: u128) ?u128 {
    if (a == 0 or b == 0) return 0;
    if (a > std.math.maxInt(u128) / b) return null;
    return a * b;
}

/// Safe u128 addition checking for overflow
pub fn safeAdd(a: u128, b: u128) ?u128 {
    if (a > std.math.maxInt(u128) - b) return null;
    return a + b;
}

// ============================================================================
// Tests
// ============================================================================

test "calcD basic" {
    // Equal balances
    const d = try calcD(1_000_000, 1_000_000, 100);
    try std.testing.expect(d >= 1_999_000);
    try std.testing.expect(d <= 2_001_000);
}

test "calcD with zero" {
    const d = try calcD(0, 0, 100);
    try std.testing.expectEqual(@as(u128, 0), d);
}

test "calcY roundtrip" {
    const x: u128 = 1_000_000_000;
    const y: u128 = 1_000_000_000;
    const amp: u128 = 100;

    const d = try calcD(x, y, amp);

    // After adding to x, calculate new y
    const new_x = x + 100_000;
    const new_y = try calcY(new_x, d, amp);

    // y should decrease
    try std.testing.expect(new_y < y);
}

test "simulateSwap" {
    const bal_in: u128 = 1_000_000_000_000;
    const bal_out: u128 = 1_000_000_000_000;
    const amount_in: u128 = 1_000_000;
    const amp: u128 = 100;
    const fee_bps: u64 = 30; // 0.3%

    const amount_out = try simulateSwap(bal_in, bal_out, amount_in, amp, fee_bps);

    // Should get slightly less than input due to fees
    try std.testing.expect(amount_out > 0);
    try std.testing.expect(amount_out < amount_in);
}

test "calcLpTokens initial" {
    const amt0: u128 = 1_000_000;
    const amt1: u128 = 1_000_000;

    const lp = try calcLpTokens(amt0, amt1, 0, 0, 0, 100);
    try std.testing.expectEqual(@as(u128, 1_000_000), lp);
}

test "getCurrentAmp during ramp" {
    const amp = getCurrentAmp(100, 200, 0, 100, 50);
    try std.testing.expectEqual(@as(u64, 150), amp);
}

test "sqrt" {
    try std.testing.expectEqual(@as(u128, 10), sqrt(100));
    try std.testing.expectEqual(@as(u128, 31), sqrt(1000));
    try std.testing.expectEqual(@as(u128, 1000), sqrt(1_000_000));
}

test "calcMinOutput" {
    const expected: u128 = 1_000_000;
    const slippage: u64 = 100; // 1%

    const min = calcMinOutput(expected, slippage);
    try std.testing.expectEqual(@as(u128, 990_000), min);
}
