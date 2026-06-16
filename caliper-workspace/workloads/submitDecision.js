'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class SubmitDecisionWorkload extends WorkloadModuleBase {
  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    this.txIndex = 0;
  }

  async submitTransaction() {
    const id = `CAL_${this.workerIndex}_${Date.now()}_${this.txIndex++}`;

    const request = {
      contractId: this.roundArguments.contractId,
      contractFunction: 'SubmitDecision',
      invokerIdentity: this.roundArguments.invokerIdentity,
      contractArguments: [
        id,
        this.roundArguments.twinId,
        this.roundArguments.ruleId,
        this.roundArguments.action,
        this.roundArguments.priority,
        this.roundArguments.data,
        this.roundArguments.ipfsCid
      ],
      readOnly: false
    };

    await this.sutAdapter.sendRequests(request);
  }
}

function createWorkloadModule() {
  return new SubmitDecisionWorkload();
}

module.exports.createWorkloadModule = createWorkloadModule;
