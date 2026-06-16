'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class QueryAllMultiOrg extends WorkloadModuleBase {
  constructor() {
    super();
    this.invokers = ['AdminOrg1A', 'AdminOrg2A', 'AdminOrg3A'];
  }

  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    this.workerIndex = workerIndex;
    this.contractId = roundArguments.contractId;
    this.contractFunction = roundArguments.contractFunction || 'queryAll';
  }

  async submitTransaction() {
    const invokerIdentity = this.invokers[this.workerIndex % this.invokers.length];

    const request = {
      contractId: this.contractId,
      contractFunction: this.contractFunction,
      invokerIdentity,
      contractArguments: [],
      readOnly: true,
      timeout: 120
    };

    return this.sutAdapter.sendRequests(request);
  }
}

function createWorkloadModule() {
  return new QueryAllMultiOrg();
}

module.exports.createWorkloadModule = createWorkloadModule;
