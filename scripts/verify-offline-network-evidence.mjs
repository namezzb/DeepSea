import fs from 'node:fs';

const [manifestPath, featureId, snapshotPath] = process.argv.slice(2);

if (!manifestPath || !featureId || !snapshotPath) {
  console.error('用法：node scripts/verify-offline-network-evidence.mjs <manifest> <功能 ID> <网络快照>');
  process.exit(2);
}

const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
const runtime = manifest.features?.[featureId]?.runtime;
const evidence = runtime?.offlineNetworkEvidence;
if (featureId !== 'F-050' || !evidence) {
  console.error(`${featureId} 未声明 F-050 断网状态证据契约。`);
  process.exit(2);
}

const monitoredInterfaces = evidence.monitoredInterfaces;
if (!Array.isArray(monitoredInterfaces) || monitoredInterfaces.length === 0) {
  console.error('F-050 断网状态证据缺少 monitoredInterfaces。');
  process.exit(2);
}

const snapshot = fs.readFileSync(snapshotPath, 'utf8');

function section(name, nextName) {
  const startMarker = `--- ${name} ---`;
  const start = snapshot.indexOf(startMarker);
  if (start < 0) {
    throw new Error(`网络快照缺少 ${startMarker}。`);
  }
  const contentStart = start + startMarker.length;
  const endMarker = nextName ? `--- ${nextName} ---` : null;
  const end = endMarker ? snapshot.indexOf(endMarker, contentStart) : -1;
  if (endMarker && end < 0) {
    throw new Error(`网络快照缺少 ${endMarker}。`);
  }
  return snapshot.slice(contentStart, end < 0 ? snapshot.length : end);
}

function readInterfaceBlocks(ifconfig) {
  const headers = [...ifconfig.matchAll(/^(\S+)\s+Link encap:[^\n]*(?:\n|$)/gm)];
  const blocks = new Map();
  for (let index = 0; index < headers.length; index += 1) {
    const name = headers[index][1];
    const start = headers[index].index ?? 0;
    const end = headers[index + 1]?.index ?? ifconfig.length;
    blocks.set(name, ifconfig.slice(start, end));
  }
  return blocks;
}

function nonLoopbackIpv4(block) {
  const addresses = [];
  for (const match of block.matchAll(/\binet(?: addr:|\s+)(\d{1,3}(?:\.\d{1,3}){3})/g)) {
    if (match[1] !== '127.0.0.1' && match[1] !== '0.0.0.0') addresses.push(match[1]);
  }
  return addresses;
}

function globalIpv6(block) {
  const addresses = [];
  for (const match of block.matchAll(/\binet6(?: addr:|\s+)([0-9a-fA-F:]+)/g)) {
    const address = match[1].toLowerCase();
    if (address !== '::1' && !address.startsWith('fe80:') && !address.startsWith('ff')) {
      addresses.push(address);
    }
  }
  return addresses;
}

function ipv6DefaultRoutes(routeTable) {
  const zeroAddress = '0'.repeat(32);
  const routes = [];
  for (const rawLine of routeTable.split(/\r?\n/)) {
    const fields = rawLine.trim().split(/\s+/);
    if (fields.length < 10 || fields[0].toLowerCase() !== zeroAddress || Number.parseInt(fields[1], 16) !== 0) {
      continue;
    }
    const interfaceName = fields.at(-1);
    if (monitoredInterfaces.includes(interfaceName)) routes.push(interfaceName);
  }
  return [...new Set(routes)];
}

try {
  const ifconfig = section('ifconfig', 'proc-net-route');
  section('proc-net-route', 'proc-net-ipv6-route');
  const ipv6RouteTable = section('proc-net-ipv6-route');
  const blocks = readInterfaceBlocks(ifconfig);
  const interfaceStates = monitoredInterfaces.map((name) => {
    const block = blocks.get(name);
    return {
      name,
      present: Boolean(block),
      ipv4: block ? nonLoopbackIpv4(block) : [],
      globalIpv6: block ? globalIpv6(block) : []
    };
  });
  const activeAddresses = interfaceStates.filter((state) => state.ipv4.length > 0 || state.globalIpv6.length > 0);
  const defaultRoutes = ipv6DefaultRoutes(ipv6RouteTable);
  const summary = {
    monitoredInterfaces,
    interfaceStates,
    ipv6DefaultRoutes: defaultRoutes
  };

  if (activeAddresses.length > 0 || defaultRoutes.length > 0) {
    console.error(`F-050 断网状态不成立：${JSON.stringify(summary)}`);
    process.exit(1);
  }

  console.log(`F-050 断网状态通过：${JSON.stringify(summary)}`);
} catch (error) {
  console.error(`F-050 断网状态快照无效：${error instanceof Error ? error.message : String(error)}`);
  process.exit(1);
}
