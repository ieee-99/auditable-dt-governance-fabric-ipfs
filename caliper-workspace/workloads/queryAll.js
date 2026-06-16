'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class QueryAllWorkload extends WorkloadModuleBase {
  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
  }

  async submitTransaction() {
    const request = {
      contractId: this.roundArguments.contractId,
      contractFunction: 'QueryAllDecisions',
      invokerIdentity: this.roundArguments.invokerIdentity,
      contractArguments: [],
      readOnly: true
    };

    await this.sutAdapter.sendRequests(request);
  }
}

function createWorkloadModule() {
  return new QueryAllWorkload();
}

module.exports.createWorkloadModule = createWorkloadModule;
