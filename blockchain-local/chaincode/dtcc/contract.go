package main

import (
	"encoding/json"
	"fmt"

	"github.com/hyperledger/fabric-contract-api-go/contractapi"
)

type SmartContract struct {
	contractapi.Contract
}

type DTRecord struct {
	ID      string `json:"id"`
	Payload string `json:"payload"`
	Hash    string `json:"hash"`
	IPFSCid string `json:"ipfsCid"`
	Ts      int64  `json:"ts"`
}

func (s *SmartContract) Put(ctx contractapi.TransactionContextInterface, id string, payload string, hash string, ipfsCid string, ts int64) error {
	rec := DTRecord{ID: id, Payload: payload, Hash: hash, IPFSCid: ipfsCid, Ts: ts}
	b, err := json.Marshal(rec)
	if err != nil {
		return err
	}
	return ctx.GetStub().PutState(id, b)
}

func (s *SmartContract) Get(ctx contractapi.TransactionContextInterface, id string) (*DTRecord, error) {
	b, err := ctx.GetStub().GetState(id)
	if err != nil {
		return nil, err
	}
	if b == nil {
		return nil, fmt.Errorf("not found: %s", id)
	}
	var rec DTRecord
	if err := json.Unmarshal(b, &rec); err != nil {
		return nil, err
	}
	return &rec, nil
}

func (s *SmartContract) Delete(ctx contractapi.TransactionContextInterface, id string) error {
	return ctx.GetStub().DelState(id)
}
