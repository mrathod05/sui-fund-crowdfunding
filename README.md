# SuiFund: Decentralized Crowdfunding on Sui

A robust crowdfunding smart contract built on the Sui Network. This project demonstrates the transition from Account-Centric (Aptos/EVM) architectures to Sui's Object-Centric model. It implements a "Kickstarter" style system where users donate SUI coins to a shared Campaign object and receive a unique Receipt NFT as proof of donation.

## 🚀 Key Technical Concepts

This project was built to demonstrate three core Sui Move patterns:

1. **Shared Objects**: Unlike Aptos resources (which live under an account), the Campaign object is shared globally, allowing anyone to interact with it simultaneously.

2. **The Capability Pattern**: Authorization is not done via sender checks (e.g., `assert!(sender == @admin)`). Instead, administrative actions require ownership of an `AdminCap` object. If you own the object, you have the power.

3. **The Receipt Pattern (State Optimization)**: Instead of storing a massive `Table<Address, Amount>` inside the contract (which bloats state and costs gas), the contract issues a `Receipt` object to the donor. To get a refund, the donor must present the receipt. This shifts storage costs to the user.

## ⚔️ Aptos vs. Sui Architecture Comparison

| Feature          | How I'd do it in Aptos                   | How it is done here (Sui)                           |
| ---------------- | ---------------------------------------- | --------------------------------------------------- |
| Campaign Storage | `move_to(admin, Campaign)`               | `transfer::share_object(Campaign)`                  |
| Donor Tracking   | `SmartVector` or `Table` inside Campaign | No internal tracking. Users hold `Receipt` objects. |
| Auth             | `signer::address_of(account) == admin`   | Pass `AdminCap` object into function.               |
| Refunds          | Lookup user in `Table`, update state     | Burn `Receipt` object, unlock funds.                |
