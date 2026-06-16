'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class DtccSubmit extends WorkloadModuleBase {
  constructor() {
    super();
    this.txIndex = 0;
  }

  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);

    this.channelName = roundArguments.channelName || 'dtchannel';
    this.contractId = roundArguments.contractId || 'dtcc';

    this.twinId = roundArguments.twinId || 'TWIN_A';
    this.ruleId = roundArguments.ruleId || 'RULE_TEMP_HIGH';
    this.action = roundArguments.action || 'REDUCE_SPEED';
    this.priority = roundArguments.priority || 'HIGH';
    this.data = roundArguments.data || 'temp=87;pressure=1.2';
    this.ipfsCid = roundArguments.ipfsCid || 'bafy...cid';

    this.idPrefix = roundArguments.idPrefix || 'DT_';
    this.invokers = Array.isArray(roundArguments.invokers) ? roundArguments.invokers : [];
  }

  async submitTransaction() {
    const local = this.txIndex++;
    const id = `${this.idPrefix}${String(this.roundIndex).padStart(2,'0')}${String(this.workerIndex).padStart(2,'0')}${String(local).padStart(10,'0')}`;
    const invokerIdentity = this.invokers.length ? this.invokers[this.workerIndex % this.invokers.length] : undefined;

    const req = {
      channel: this.channelName,
      contractId: this.contractId,
      contractFunction: 'SubmitDecision',
      contractArguments: [id, this.twinId, this.ruleId, this.action, this.priority, this.data, this.ipfsCid],
      readOnly: false
    };

    if (invokerIdentity) {
      req.invokerIdentity = invokerIdentity;
    }

    return this.sutAdapter.sendRequests(req);
  }
}

function createWorkloadModule() {
  return new DtccSubmit();
}

module.exports.createWorkloadModule = createWorkloadModule;
