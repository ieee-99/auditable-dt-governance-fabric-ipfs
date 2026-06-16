'use strict';
const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class SubmitDecisionMultiOrg extends WorkloadModuleBase {
  constructor() { super(); this.txIndex = 0; }

  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    this.workerIndex = workerIndex;
    this.contractId = roundArguments.contractId;
    this.contractFunction = roundArguments.contractFunction || 'SubmitDecision';
    this.assetPrefix = roundArguments.assetPrefix || 'DEC';
  }

  async submitTransaction() {
    const ts = Date.now();
    const id = `${this.assetPrefix}_w${this.workerIndex}_${ts}_${this.txIndex++}`;
    return this.sutAdapter.sendRequests({
      contractId: this.contractId,
      contractFunction: this.contractFunction,
      invokerIdentity: 'AdminOrg1A',
      contractArguments: [id, `DT_W${this.workerIndex}`, 'rule_bench', 'BENCH_ACTION', 'MEDIUM',
        JSON.stringify({ worker: this.workerIndex, ts }), 'QmBench'],
      timeout: 30
    });
  }
}

module.exports.createWorkloadModule = () => new SubmitDecisionMultiOrg();
