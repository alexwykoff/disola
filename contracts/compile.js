const solc=require('solc'),fs=require('fs');
const src=fs.readFileSync(process.argv[2],'utf8');
const out=JSON.parse(solc.compile(JSON.stringify({language:'Solidity',sources:{'MandateVault.sol':{content:src}},settings:{optimizer:{enabled:true,runs:200},evmVersion:'cancun',outputSelection:{'*':{'*':['abi','evm.bytecode.object']}}}})));
(out.errors||[]).forEach(e=>console.error(e.formattedMessage));
const c=out.contracts['MandateVault.sol'].MandateVault;
fs.writeFileSync(process.argv[3],JSON.stringify({abi:c.abi,bytecode:'0x'+c.evm.bytecode.object},null,1));console.log('compiled',c.evm.bytecode.object.length/2,'bytes');
