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
    expect(await vault.spentInPeriod()).to.equal(E(0.5));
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

  it("resets the period after periodSeconds", async () => {
    const { vault, agent, payee } = await deploy();
    await vault.connect(agent).pay(payee.address, E(1), INV);
    await vault.connect(agent).pay(payee.address, E(1), INV);
    await time.increase(86400);
    await expect(vault.connect(agent).pay(payee.address, E(1), INV)).to.emit(vault, "Paid");
    expect(await vault.spentInPeriod()).to.equal(E(1));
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
});
