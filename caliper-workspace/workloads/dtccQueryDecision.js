'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class DtccQueryDecision extends WorkloadModuleBase {
  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);

    this.channelName = roundArguments.channelName || 'dtchannel';
    this.contractId = roundArguments.contractId || 'dtcc';

    this.idPrefix = roundArguments.idPrefix || 'DT_';
    this.maxLocal = Number.isFinite(roundArguments.maxLocal) ? roundArguments.maxLocal : 10000;
    this.invokers = Array.isArray(roundArguments.invokers) ? roundArguments.invokers : [];
  }

  async submitTransaction() {
    const pick = Math.floor(Math.random() * this.maxLocal);
    const id = `${this.idPrefix}${String(this.roundIndex).padStart(2,'0')}${String(this.workerIndex).padStart(2,'0')}${String(pick).padStart(10,'0')}`;
    const invokerIdentity = this.invokers.length ? this.invokers[this.workerIndex % this.invokers.length] : undefined;

    const req = {
      channel: this.channelName,
      contractId: this.contractId,
      contractFunction: 'QueryDecision',
      contractArguments: [id],
      readOnly: true
    };

    if (invokerIdentity) {
      req.invokerIdentity = invokerIdentity;
    }

    return this.sutAdapter.sendRequests(req);
  }
}

function createWorkloadModule() {
  return new DtccQueryDecision();
}

module.exports.createWorkloadModule = createWorkloadModule;
