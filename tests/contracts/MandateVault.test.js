const { expect } = require("chai");
const { ethers } = require("hardhat");
const { time } = require("@nomicfoundation/hardhat-network-helpers");

const LEI = ethers.zeroPadBytes(ethers.toUtf8Bytes("5493001KJTIIGC8Y1R12"), 20);
const INV = ethers.id("invoice-1");
const E = (n) => ethers.parseEther(String(n));

async function deploy() {
  const [principal, agent, payee, attacker, other] = await ethers.getSigners();
  const V = await ethers.getContractFactory("MandateVault");
  const vault = await V.deploy(agent.address, E(1), E(2), 86400, { value: E(10) });
  await vault.connect(principal).approvePayee(payee.address, LEI);
  return { vault, principal, agent, payee, attacker, other };
}

describe("MandateVault", () => {
  it("stores the mandate at deploy", async () => {
    const { vault, principal, agent } = await deploy();
    expect(await vault.principal()).to.equal(principal.address);
    expect(await vault.agent()).to.equal(agent.address);
    expect(await vault.perTxLimit()).to.equal(E(1));
    expect(await vault.periodLimit()).to.equal(E(2));
    expect(await vault.periodSeconds()).to.equal(86400n);
  });

  it("pays an approved payee within limits and emits Paid", async () => {
    const { vault, agent, payee } = await deploy();
    const tx = vault.connect(agent).pay(payee.address, E(0.5), INV);
    await expect(tx).to.emit(vault, "Paid").withArgs(payee.address, LEI, E(0.5), INV);
    await expect(tx).to.changeEtherBalance(payee, E(0.5));
    expect(await vault.spentInWindow()).to.equal(E(0.5));
  });

  it("rejects a caller that is not the agent", async () => {
    const { vault, attacker, payee } = await deploy();
    await expect(vault.connect(attacker).pay(payee.address, E(0.1), INV)).to.be.revertedWithCustomError(vault, "NotAgent");
  });

  it("rejects a payee that is not approved", async () => {
    const { vault, agent, attacker } = await deploy();
    await expect(vault.connect(agent).pay(attacker.address, E(0.1), INV)).to.be.revertedWithCustomError(vault, "PayeeNotApproved");
  });

  it("rejects a payment over the per-tx limit", async () => {
    const { vault, agent, payee } = await deploy();
    await expect(vault.connect(agent).pay(payee.address, E(1.5), INV)).to.be.revertedWithCustomError(vault, "OverPerTx");
  });

  it("rejects a payment that would exceed the period limit", async () => {
    const { vault, agent, payee } = await deploy();
    await vault.connect(agent).pay(payee.address, E(1), INV);
    await vault.connect(agent).pay(payee.address, E(1), INV);
    await expect(vault.connect(agent).pay(payee.address, E(0.1), INV)).to.be.revertedWithCustomError(vault, "OverPeriod");
  });

  it("frees allowance once payments leave the window", async () => {
    const { vault, agent, payee } = await deploy();
    await vault.connect(agent).pay(payee.address, E(1), INV);
    await vault.connect(agent).pay(payee.address, E(1), INV);
    await time.increase(86400);
    await expect(vault.connect(agent).pay(payee.address, E(1), INV)).to.emit(vault, "Paid");
    expect(await vault.spentInWindow()).to.equal(E(1));
    expect(await vault.spendHead()).to.equal(2n);
    expect(await vault.spendTail()).to.equal(3n);
  });

  it("lets only the principal revoke, and blocks payments after", async () => {
    const { vault, principal, agent, payee, attacker } = await deploy();
    await expect(vault.connect(attacker).revoke()).to.be.revertedWithCustomError(vault, "NotPrincipal");
    await expect(vault.connect(principal).revoke()).to.emit(vault, "MandateRevoked");
    await expect(vault.connect(agent).pay(payee.address, E(0.1), INV)).to.be.revertedWithCustomError(vault, "Revoked");
  });

  it("lets only the principal approve payees", async () => {
    const { vault, agent, other } = await deploy();
    await expect(vault.connect(agent).approvePayee(other.address, LEI)).to.be.revertedWithCustomError(vault, "NotPrincipal");
  });

  it("reverts when the payee refuses the transfer", async () => {
    const { vault, principal, agent } = await deploy();
    const R = await ethers.getContractFactory("RejectingPayee");
    const r = await R.deploy();
    await vault.connect(principal).approvePayee(await r.getAddress(), LEI);
    await expect(vault.connect(agent).pay(await r.getAddress(), E(0.1), INV)).to.be.revertedWithCustomError(vault, "TransferFailed");
  });

  it("accepts plain deposits", async () => {
    const { vault, other } = await deploy();
    await expect(other.sendTransaction({ to: await vault.getAddress(), value: E(1) })).to.changeEtherBalance(vault, E(1));
  });

  // Regression for the tumbling-window bug (formal/Disola/Contract/MandateVault.lean,
  // demo trace): the old contract accepted the full limit one second before
  // the period ended and the full limit again one second later.
  it("rejects the boundary double spend the tumbling window allowed", async () => {
    const [principal, agent, payee] = await ethers.getSigners();
    const V = await ethers.getContractFactory("MandateVault");
    const vault = await V.connect(principal).deploy(agent.address, E(2), E(2), 86400, { value: E(10) });
    await vault.connect(principal).approvePayee(payee.address, LEI);
    // The old contract's first period started at the deploy block.
    const t0 = BigInt((await ethers.provider.getBlock(vault.deploymentTransaction().blockNumber)).timestamp);
    await time.setNextBlockTimestamp(t0 + 86399n);
    await vault.connect(agent).pay(payee.address, E(2), INV);
    await time.setNextBlockTimestamp(t0 + 86400n);
    await expect(vault.connect(agent).pay(payee.address, E(2), INV)).to.be.revertedWithCustomError(vault, "OverPeriod");
    // Still blocked one second before the first payment leaves the window...
    await time.setNextBlockTimestamp(t0 + 86399n + 86399n);
    await expect(vault.connect(agent).pay(payee.address, 1n, INV)).to.be.revertedWithCustomError(vault, "OverPeriod");
    // ...and allowed exactly when it does (window is (t - period, t], as in the SQL rule).
    await time.setNextBlockTimestamp(t0 + 86399n + 86400n);
    await expect(vault.connect(agent).pay(payee.address, E(2), INV)).to.emit(vault, "Paid");
  });

  it("matches a sliding-window oracle over a random payment sequence", async () => {
    const [principal, agent, payee] = await ethers.getSigners();
    const period = 1000n, limit = 100n, perTx = 40n;
    const V = await ethers.getContractFactory("MandateVault");
    const vault = await V.connect(principal).deploy(agent.address, perTx, limit, period, { value: E(1) });
    await vault.connect(principal).approvePayee(payee.address, LEI);
    let seed = 12345;
    const rnd = (n) => { seed = (seed * 1103515245 + 12345) % 2147483648; return seed % n; };
    const accepted = [];
    const windowSum = (t) => accepted.filter(([at]) => at + period > t).reduce((a, [, x]) => a + x, 0n);
    let t = BigInt(await time.latest());
    let ok = 0, rejected = 0;
    for (let i = 0; i < 150; i++) {
      t += BigInt(1 + rnd(400));
      const amount = BigInt(1 + rnd(Number(perTx)));
      await time.setNextBlockTimestamp(t);
      const expectOk = windowSum(t) + amount <= limit;
      const tx = vault.connect(agent).pay(payee.address, amount, INV);
      if (expectOk) { await expect(tx).to.emit(vault, "Paid"); accepted.push([t, amount]); ok++; }
      else { await expect(tx).to.be.revertedWithCustomError(vault, "OverPeriod"); rejected++; }
      // The safety property itself: no window ending at a payment exceeds the limit.
      expect(windowSum(t)).to.be.lte(limit);
      expect(await vault.spentInWindow()).to.equal(windowSum(t));
    }
    expect(ok).to.be.greaterThan(20);
    expect(rejected).to.be.greaterThan(20);
  });

  it("rejects a zero amount", async () => {
    const { vault, agent, payee } = await deploy();
    await expect(vault.connect(agent).pay(payee.address, 0, INV)).to.be.revertedWithCustomError(vault, "ZeroAmount");
  });

  it("refuses a zero-length period at deploy", async () => {
    const [, agent] = await ethers.getSigners();
    const V = await ethers.getContractFactory("MandateVault");
    await expect(V.deploy(agent.address, E(1), E(2), 0)).to.be.revertedWithCustomError(V, "InvalidMandate");
  });

  it("caps payments in one window and prunes them all in one bounded call", async () => {
    const [principal, agent, payee] = await ethers.getSigners();
    const V = await ethers.getContractFactory("MandateVault");
    const vault = await V.connect(principal).deploy(agent.address, 1n, 10n ** 18n, 86400, { value: E(1) });
    await vault.connect(principal).approvePayee(payee.address, LEI);
    const max = await vault.MAX_PAYMENTS_IN_WINDOW();
    for (let i = 0n; i < max; i++) await vault.connect(agent).pay(payee.address, 1n, INV);
    await expect(vault.connect(agent).pay(payee.address, 1n, INV)).to.be.revertedWithCustomError(vault, "TooManyPayments");
    await time.increase(86400);
    const tx = await vault.connect(agent).pay(payee.address, 1n, INV);
    const rc = await tx.wait();
    expect(await vault.spendHead()).to.equal(max);
    expect(await vault.spentInWindow()).to.equal(1n);
    expect(rc.gasUsed).to.be.lt(5_000_000n);
  });

  // Regression for funds_locked_after_revoke: the principal must be able to
  // recover the balance after revoking.
  it("lets the principal withdraw everything after revoking", async () => {
    const { vault, principal, agent, payee } = await deploy();
    await vault.connect(agent).pay(payee.address, E(1), INV);
    await vault.connect(principal).revoke();
    const bal = await ethers.provider.getBalance(await vault.getAddress());
    expect(bal).to.equal(E(9));
    const tx = vault.connect(principal).withdraw(principal.address, bal);
    await expect(tx).to.emit(vault, "Withdrawn").withArgs(principal.address, bal);
    await expect(tx).to.changeEtherBalances([vault, principal], [-bal, bal]);
  });

  it("lets the principal withdraw before revoking, and only the principal", async () => {
    const { vault, principal, agent, attacker } = await deploy();
    await expect(vault.connect(agent).withdraw(agent.address, E(1))).to.be.revertedWithCustomError(vault, "NotPrincipal");
    await expect(vault.connect(attacker).withdraw(attacker.address, E(1))).to.be.revertedWithCustomError(vault, "NotPrincipal");
    await expect(vault.connect(principal).withdraw(attacker.address, E(3))).to.changeEtherBalance(attacker, E(3));
  });

  it("reverts a withdrawal the recipient refuses or the balance cannot cover", async () => {
    const { vault, principal } = await deploy();
    const R = await ethers.getContractFactory("RejectingPayee");
    const r = await R.deploy();
    await expect(vault.connect(principal).withdraw(await r.getAddress(), E(1))).to.be.revertedWithCustomError(vault, "TransferFailed");
    await expect(vault.connect(principal).withdraw(principal.address, E(11))).to.be.revertedWithCustomError(vault, "TransferFailed");
  });
});
