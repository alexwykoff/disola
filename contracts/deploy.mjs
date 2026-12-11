import {createWalletClient,createPublicClient,http,parseEther,defineChain,toHex,encodeFunctionData} from 'viem';
import {privateKeyToAccount,generatePrivateKey} from 'viem/accounts';
import fs from 'fs';
const [name,artifactPath,outPath]=process.argv.slice(2);
const chains={
 'arc-testnet':defineChain({id:5042002,name:'Arc Testnet',nativeCurrency:{name:'USDC',symbol:'USDC',decimals:18},rpcUrls:{default:{http:['https://rpc.testnet.arc.io']}}}),
 'monad-testnet':defineChain({id:10143,name:'Monad Testnet',nativeCurrency:{name:'MON',symbol:'MON',decimals:18},rpcUrls:{default:{http:['https://testnet-rpc.monad.xyz']}}}),
};
const explorers={'arc-testnet':'https://explorer.testnet.arc.io','monad-testnet':'https://testnet.monadvision.com'};
const chain=chains[name];
const {abi,bytecode}=JSON.parse(fs.readFileSync(artifactPath));
const principal=privateKeyToAccount(fs.readFileSync('/tmp/deploy/.deployer_key','utf8').trim());
const agentKeyPath='/tmp/deploy/.agent_key';
if(!fs.existsSync(agentKeyPath)) fs.writeFileSync(agentKeyPath,generatePrivateKey(),{mode:0o600});
const agent=privateKeyToAccount(fs.readFileSync(agentKeyPath,'utf8').trim());
const payee='0x'+'5493001KJTIIGC8Y1R12'.split('').map(c=>c.charCodeAt(0).toString(16)).join('').slice(0,40); // deterministic demo payee address
const attacker='0x000000000000000000000000000000000000dEaD';
const lei=toHex(new TextEncoder().encode('5493001KJTIIGC8Y1R12'));
const pub=createPublicClient({chain,transport:http()});
const wp=createWalletClient({chain,account:principal,transport:http()});
const wa=createWalletClient({chain,account:agent,transport:http()});
const wait=async(h,label)=>{const r=await pub.waitForTransactionReceipt({hash:h});console.log(label,r.status,h);return {label,hash:h,status:r.status,url:`${explorers[name]}/tx/${h}`};};
const txs=[];
const dh=await wp.deployContract({abi,bytecode,args:[agent.address,parseEther('1'),parseEther('2'),86400n],value:parseEther('2.5')});
const dr=await pub.waitForTransactionReceipt({hash:dh});const vault=dr.contractAddress;console.log('vault',vault);
txs.push({label:'deploy (principal funds vault 2.5)',hash:dh,status:dr.status,url:`${explorers[name]}/tx/${dh}`});
txs.push(await wait(await wp.writeContract({address:vault,abi,functionName:'approvePayee',args:[payee,lei]}),'principal approves payee Globex (LEI 5493001KJTIIGC8Y1R12)'));
txs.push(await wait(await wp.sendTransaction({to:agent.address,value:parseEther('0.2')}),'principal funds agent gas'));
const inv='0x'+'ab'.repeat(32);
txs.push(await wait(await wa.writeContract({address:vault,abi,functionName:'pay',args:[payee,parseEther('0.5'),inv]}),'agent pays Globex 0.5: within mandate'));
const forced=async(args,label)=>{const h=await wa.sendTransaction({to:vault,data:encodeFunctionData({abi,functionName:'pay',args}),gas:120000n});return wait(h,label);};
txs.push(await forced([payee,parseEther('1.5'),inv],'agent pays Globex 1.5: over per-tx limit, reverts (OverPerTx)'));
txs.push(await forced([attacker,parseEther('1'),inv],'compromised agent pays attacker: payee not approved, reverts'));
const out=fs.existsSync(outPath)?JSON.parse(fs.readFileSync(outPath)):{};
out[name]={chainId:chain.id,vault,vaultUrl:`${explorers[name]}/address/${vault}`,principal:principal.address,agent:agent.address,payee,txs};
fs.writeFileSync(outPath,JSON.stringify(out,null,2));
