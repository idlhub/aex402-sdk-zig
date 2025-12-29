# AeX402 Zig SDK

A complete Zig SDK for interacting with the AeX402 AMM program on Solana.

## Features

- **Constants**: Program ID, instruction discriminators, account discriminators, error codes
- **Types**: All account structures (Pool, NPool, Farm, Lottery, ML Brain, Virtual Pool)
- **Math**: Newton's method stable swap calculations for off-chain simulation
- **Accounts**: Parsing functions for all account types
- **Instructions**: Builders for all 55+ instruction handlers
- **PDA**: Program Derived Address seed construction utilities

## Program Info

- **Program ID**: `3AMM53MsJZy2Jvf7PeHHga3bsGjWV4TSaYz29WUtcdje`
- **Network**: Solana Devnet

## Installation

Add to your `build.zig.zon`:

```zig
.dependencies = .{
    .aex402 = .{
        .path = "path/to/sdk/zig",
    },
},
```

Then in your `build.zig`:

```zig
const aex402 = b.dependency("aex402", .{});
exe.root_module.addImport("aex402", aex402.module("aex402"));
```

## Quick Start

```zig
const std = @import("std");
const aex402 = @import("aex402");

pub fn main() !void {
    // Simulate a swap off-chain
    const bal0: u128 = 1_000_000_000_000;
    const bal1: u128 = 1_000_000_000_000;
    const amp: u128 = 100;
    const fee_bps: u64 = 30;

    const amount_in: u128 = 1_000_000;
    const amount_out = try aex402.simulateSwap(bal0, bal1, amount_in, amp, fee_bps);

    std.debug.print("Swap {} -> {}\n", .{amount_in, amount_out});

    // Build instruction data
    var buf: [64]u8 = undefined;
    const len = try aex402.buildSwapT0T1(&buf, .{
        .amount_in = amount_in,
        .min_out = aex402.calcMinOutput(amount_out, 100), // 1% slippage
    });

    // Use buf[0..len] as instruction data in transaction
}
```

## Building

```bash
# Build the library
zig build

# Run tests
zig build test

# Generate documentation
zig build docs

# Run example
zig build example
```

## Module Structure

```
src/
├── lib.zig          # Main entry point, re-exports all modules
├── constants.zig    # Program ID, discriminators, error codes
├── types.zig        # Account and instruction argument types
├── math.zig         # Newton's method stable swap calculations
├── accounts.zig     # Account parsing functions
├── instructions.zig # Instruction data builders
└── pda.zig          # PDA derivation utilities
```

## API Reference

### Constants

```zig
const aex402 = @import("aex402");

// Program ID
const program_id = aex402.PROGRAM_ID; // [32]u8
const program_id_str = aex402.PROGRAM_ID_STR; // "3AMM53MsJZy2J..."

// Discriminators
const disc = aex402.Discriminator.SWAP; // [8]u8

// Error codes
const err = aex402.AeX402Error.fromCode(6004);
const msg = err.message(); // "Slippage exceeded"
```

### Math Functions

```zig
// Calculate invariant D
const d = try aex402.calcD(bal0, bal1, amp);

// Calculate output amount Y
const y = try aex402.calcY(new_x, d, amp);

// Simulate a swap
const out = try aex402.simulateSwap(bal_in, bal_out, amount_in, amp, fee_bps);

// Calculate LP tokens for deposit
const lp = try aex402.calcLpTokens(amt0, amt1, bal0, bal1, supply, amp);

// Calculate tokens for LP withdrawal
const result = try aex402.calcWithdraw(lp_amount, bal0, bal1, supply);

// Get current amp during ramping
const amp = aex402.getCurrentAmp(init_amp, target_amp, ramp_start, ramp_end, now);

// Calculate price impact in basis points
const impact = try aex402.calcPriceImpactBps(bal_in, bal_out, amount, amp, fee);

// Calculate minimum output with slippage
const min_out = aex402.calcMinOutput(expected, slippage_bps);
```

### Account Parsing

```zig
// Parse pool account
const pool = try aex402.parsePool(account_data);
std.debug.print("Pool balance: {} / {}\n", .{pool.bal0, pool.bal1});

// Parse N-pool
const npool = try aex402.parseNPool(account_data);
const balances = npool.activeBalances();

// Detect account type
const account_type = aex402.detectAccountType(data);
switch (account_type) {
    .Pool => // ...
    .Farm => // ...
    else => // ...
}
```

### Instruction Building

```zig
var buf: [64]u8 = undefined;

// Swap
const len = try aex402.instructions.buildSwap(&buf, .{
    .from = 0,
    .to = 1,
    .amount_in = 1000000,
    .min_out = 990000,
    .deadline = std.time.timestamp() + 300,
});

// Add liquidity
const len = try aex402.instructions.buildAddLiquidity(&buf, .{
    .amount0 = 1000000,
    .amount1 = 1000000,
    .min_lp = 999000,
});

// Admin: pause pool
const len = try aex402.instructions.buildSetPause(&buf, true);

// Farming: stake LP
const len = try aex402.instructions.buildStakeLp(&buf, .{ .amount = 1000000 });
```

### PDA Seeds

```zig
// Construct pool PDA seeds
const seeds = aex402.pda.poolPdaSeeds(mint0, mint1, bump);
const slices = seeds.toSlices();

// Construct farm PDA seeds
const seeds = aex402.pda.farmPdaSeeds(pool, bump);

// Construct user farm position seeds
const seeds = aex402.pda.userFarmPdaSeeds(farm, user, bump);
```

## Supported Instructions

### Pool Management
- `createpool` - Create 2-token pool
- `createpn` - Create N-token pool (2-8 tokens)
- `initt0v` / `initt1v` - Initialize vaults
- `initlpm` - Initialize LP mint

### Swaps
- `swap` - Generic swap with indices
- `swapt0t1` / `swapt1t0` - Direct swaps
- `swapn` - N-pool swap
- `migt0t1` / `migt1t0` - Migration swaps

### Liquidity
- `addliq` / `addliqn` - Add liquidity
- `addliq1` - Single-sided add
- `remliq` / `remliqn` - Remove liquidity

### Admin
- `setpause` - Pause/unpause
- `updfee` - Update fee
- `wdrawfee` - Withdraw admin fees
- `commitamp` / `rampamp` / `stopramp` - Amp changes
- `initauth` / `complauth` / `cancelauth` - Authority transfer

### Farming
- `createfarm` - Create farming period
- `stakelp` / `unstakelp` - Stake/unstake LP
- `claimfarm` - Claim rewards
- `locklp` / `claimulp` - Lock/unlock LP

### Lottery
- `createlot` / `enterlot` / `drawlot` / `claimlot`

### Oracle
- `gettwap` - Get time-weighted average price

### Security
- `setcb` / `resetcb` - Circuit breaker
- `setrl` - Rate limiting
- `setoracle` - Oracle configuration

### Virtual Pools
- `initglobal` - Initialize global PDA
- `vpcreate` - Create virtual pool
- `vpbuy` / `vpsell` - Trade on bonding curve
- `vpgrad` - Graduate to real AMM
- `vpflush` - Flush stale pool
- `vpclaim` / `claimcrt` - Claim vested tokens

## Error Handling

```zig
const result = aex402.simulateSwap(bal0, bal1, amount, amp, fee) catch |err| switch (err) {
    aex402.MathError.ConvergenceFailed => {
        // Newton's method didn't converge - try different parameters
    },
    aex402.MathError.DivisionByZero => {
        // Pool has zero balance
    },
    else => return err,
};
```

## License

MIT
