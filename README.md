
 ManeMarket 💇‍♀️

A decentralized marketplace for buying and selling premium hair products on the Stacks blockchain with authenticity verification and bulk purchasing DAOs.

 Table of Contents

 Overview
 Features
 Contract Architecture
 Smart Contract Functions
 Getting Started
 Installation
 Testing
 Error Codes
 Security Considerations

 Overview

ManeMarket is a Web3native marketplace designed specifically for the premium hair product industry. It leverages the Stacks blockchain to provide transparency, authenticity verification, and innovative bulk purchasing mechanisms through DAOs. The platform enables sellers to list verified products while allowing buyers to purchase individually or collectively through organized purchasing groups.

 Features

 Product Management
 Seller Listings: Sellers can create product listings with detailed metadata, pricing, and inventory
 Authenticity Verification: Contract owner verifies products to maintain marketplace quality standards
 Inventory Tracking: Realtime inventory management with automatic deductions on purchase
 Metadata Storage: Support for external metadata URIs (IPFS compatible)

 Marketplace Trading
 Direct Purchases: Buy verified products immediately with automatic transactions
 Price Transparency: All pricing visible onchain with no hidden fees
 Platform Fees: Configurable 010% platform fees with automatic distribution
 Purchase History: Immutable record of all transactions

 Bulk Purchasing DAOs
 DAO Creation: Users can create DAOs targeting specific products and quantities
 Member Contribution: DAO members contribute funds collectively to reach purchase targets
 Bulk Discounts: Larger purchases enable better perunit pricing negotiation
 Democratic Execution: DAO creators execute purchases once funding targets are met

 Reputation System
 Seller Metrics: Track total sales, verified products count, and ratings
 Trustworthiness: Buyers can assess seller reliability before purchasing
 Performance Incentives: Highreputation sellers build buyer confidence

 Contract Architecture


ManeMarket Smart Contract (manemarket.clar)
 Constants (Error codes, Contract owner)
 State Variables (IDs, Platform settings)
 Data Structures
 Products Map
 Seller Reputation Map
 DAOs Map
 DAO Members Map
 Purchases Map
 Product Management Functions
 Marketplace Functions
 DAO Management Functions
 Reputation & Analytics
 Platform Management Functions


 Smart Contract Functions

 Product Management

listproduct  Seller lists a new product

(listproduct name description priceperunit quantity metadatauri)
 Returns: productid


verifyproduct  Contract owner verifies product authenticity

(verifyproduct productid)
 Returns: true  error


updateproductquantity  Seller updates available inventory

(updateproductquantity productid newquantity)
 Returns: true  error


getproduct  Retrieve product details

(getproduct productid)
 Returns: Product data structure


 Marketplace Trading

buyproduct  Purchase verified products directly

(buyproduct productid quantity)
 Returns: { purchaseid, totalcost, platformfee }  error


 DAO Functions

createdao  Create new bulk purchasing DAO

(createdao daoname targetproductid targetquantity)
 Returns: daoid  error


joindao  Join existing DAO

(joindao daoid memberquantity)
 Returns: true  error


contributetodao  Add funds to DAO purchase

(contributetodao daoid amount)
 Returns: true  error


executedaopurchase  Execute bulk purchase when funded

(executedaopurchase daoid)
 Returns: true  error


 Analytics & Platform

getsellerreputation  View seller metrics

(getsellerreputation seller)
 Returns: Reputation data  none


getpurchase  Retrieve purchase details

(getpurchase purchaseid)
 Returns: Purchase record  none


getdao  View DAO details

(getdao daoid)
 Returns: DAO data structure  none


setplatformfee  Update platform fee (owner only)

(setplatformfee newfeepercent)
 Returns: true  error (fee: 010%)


 Getting Started

 Prerequisites
 Clarinet CLI installed
 Stacks blockchain knowledge
 Basic understanding of Clarity smart contracts

 Installation

1. Clone the repository:
bash
git clone <repositoryurl>
cd manemarket


2. Create Clarinet project:
bash
clarinet new manemarket


3. Copy the smart contract:
bash
cp manemarket.clar ./contracts/


4. Check the contract:
bash
clarinet check


 Testing

Run the Clarinet test suite to verify contract functionality:

bash
clarinet test


The contract is designed to pass `clarinet check` with zero warnings or errors.

 Error Codes

 Code  Error  Reason 

 u100  ERROWNERONLY  Only contract owner can execute 
 u101  ERRINVALIDPRODUCT  Invalid product parameters 
 u102  ERRINSUFFICIENTBALANCE  Insufficient funds for transaction 
 u103  ERRPRODUCTNOTFOUND  Product ID doesn't exist 
 u104  ERRUNAUTHORIZED  Caller not authorized for action 
 u105  ERRDAONOTFOUND  DAO ID doesn't exist 
 u106  ERRINVALIDQUANTITY  Quantity must be greater than zero 
 u107  ERRPRODUCTNOTVERIFIED  Product not yet verified 

 Security Considerations

 Current Implementation
 Owneronly Functions: Critical functions like verification are ownercontrolled
 Input Validation: All quantities and amounts are validated before processing
 State Immutability: Historical transactions cannot be altered
 No Reentrancy Risks: Clarity's design prevents reentrancy attacks
 Overflow/Underflow Protection: Clarity's type system prevents arithmetic errors

 Recommended Enhancements
 Implement multisignature verification for owner functions
 Add escrow mechanism for dispute resolution
 Implement more granular DAO governance voting
 Add product rating/review system onchain
 Consider integration with Stacks native tokens (STX)
 Implement access control via traits

 Deployment

To deploy to Mainnet:

bash
clarinet deployment generate testnet
clarinet deployment generate mainnet


Follow Stacks documentation for mainnet deployment procedures.

 License

MIT

 Contributing

Contributions welcome! Please submit pull requests with tests for any new features.

 Support

For issues or questions, please open a GitHub issue in the repository.
