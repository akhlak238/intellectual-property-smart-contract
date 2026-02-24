const {expect} = require("chai");

describe("IntellectualProperty Contract", function(){
    let propertyStorage;
    let intellectualProperty;
    let owner;
    let otherAddress;
    let user1;
    let user2;
    let verifier;

    this.beforeEach(async function(){
        [owner, otherAddress, user1, user2, verifier] = await ethers.getSigners();
        const PropertyStorage = await ethers.getContractFactory("PropertyStorage");
        const IntellectualProperty = await ethers.getContractFactory("IntellectualProperty");

        propertyStorage = await PropertyStorage.deploy();
        intellectualProperty = await IntellectualProperty.deploy(await propertyStorage.getAddress());
        await propertyStorage.setBusinessLogicContract(await intellectualProperty.getAddress());
    });

    describe("PropertyStorage constructor", function(){
        it("should set deployer as owner", async function(){
            expect(await propertyStorage.owner()).to.equal(owner.address);
        });
        it("should set deployer as Admin", async function(){
            expect(await propertyStorage.isCallerAdmin(owner.address)).to.equal(true);
        });
    });

    describe("setBusinessLogic", function(){
        // it("should set business logic contract", async function(){
        //     await propertyStorage.setBusinessLogicContract(await intellectualProperty.getAddress());
        //     expect(await propertyStorage.businessLogicContract()).to.equal(await intellectualProperty.getAddress());
        // });
    
        it("should not set business logic contract if already setted", async function(){
            // await propertyStorage.setBusinessLogicContract(await intellectualProperty.getAddress());
            await expect(propertyStorage.setBusinessLogicContract(owner.address)).to.be.revertedWith("AlreadySet");
        });
    });

    describe("onlyBusinessLogic", function(){
        it("should revert is caller is not business logic contract", async function(){
            await expect(propertyStorage.connect(otherAddress).setAdmin(otherAddress.address)).to.be.revertedWith("NotBusinessLogic");
        });
    });

    //intellectual business logic testing

    describe("IntellectualProperty constructor", function(){
        it("should set propertyStorage", async function(){
            expect(await intellectualProperty.propertyStorage()).to.equal(await propertyStorage.getAddress());
        });
    });
    describe("userRegistration", function(){
        it("should register user", async function(){
            await intellectualProperty.userRegistration(user1.address);
            expect(await intellectualProperty.isUserRegistered(user1.address)).to.equal(true);
        });
    });
    it("should revert if non-admin tries to add admin", async function () {
        await expect(
            intellectualProperty.connect(user1).addAdmin(user2.address)
        ).to.be.revertedWith("NotAllowed");
    });
    describe("addAdmin", function(){
        it("should register user", async function(){
            await intellectualProperty.addAdmin(user1.address);
            expect(await intellectualProperty.isAdmin(user1.address)).to.equal(true);
        });
    });
    describe("addVerifier", function(){
        it("should register user", async function(){
            await intellectualProperty.addVerifier(verifier.address);
            expect(await intellectualProperty.isVerifier(verifier.address)).to.equal(true);
        });
    });
    describe("getHash", function(){
        it("should return the hash value", async function(){
            expect(await intellectualProperty.getHash("property")).to.equal(ethers.keccak256(ethers.toUtf8Bytes("property")));
        });
    });
    describe("create property", function(){
        it("should revert if registration date >= expiration date", async function () {
            await intellectualProperty.userRegistration(user1.address);
            const hash = await intellectualProperty.getHash("property");
        
            await expect(
                intellectualProperty.connect(user1).createIP(
                    "TestProperty",
                    0,
                    hash,
                    2000000000,
                    1700000000
                )
            ).to.be.revertedWith("InvalidDates");
        });
        it("should revert if content hash already exists", async function () {
            await intellectualProperty.userRegistration(user1.address);
            const hash = await intellectualProperty.getHash("property");
        
            await intellectualProperty.connect(user1).createIP(
                "TestProperty",
                0,
                hash,
                1700000000,
                2000000000
            );
        
            await expect(
                intellectualProperty.connect(user1).createIP(
                    "TestProperty2",
                    0,
                    hash,
                    1700000000,
                    2000000000
                )
            ).to.be.revertedWith("AlreadyInvented");
        });
        it("should create property", async function(){
            await intellectualProperty.userRegistration(user1.address);
            const hash = await intellectualProperty.getHash("property");
            expect(await intellectualProperty.connect(user1).createIP(
                "TestProperty",
                0,
                hash,
                1700000000,
                2000000000
            )).to.emit(propertyStorage, "PropertyAdded").withArgs(1);
        });
    });

    describe("property's function test cases", function(){
        let property1;
        let property2;
        this.beforeEach(async function(){
            await intellectualProperty.userRegistration(user1.address);
            await intellectualProperty.userRegistration(user2.address);
            const hash1 = await intellectualProperty.getHash("property1");
            const hash2 = await intellectualProperty.getHash("property2");
            property1 = await intellectualProperty.connect(user1).createIP(
                "TestProperty1",
                0,
                hash1,
                1700000000,
                2000000000
            );
            property2 = await intellectualProperty.connect(user1).createIP(
                "TestProperty2",
                0,
                hash2,
                1700000000,
                2000000000
            );
        });
        it("should return property", async function(){
            const property = await intellectualProperty.getProperty(1)
            expect(property.inventor).to.equal(user1.address);
        })

        it("should return intellectual property's current owner", async function(){
            expect(await intellectualProperty.getPropertyowner(1)).to.equal(user1.address);
        });
        it("should return intellectual property's inventor", async function(){
            expect(await intellectualProperty.getPropertyInventor(2)).to.equal(user1.address);
        });
        it("should return intellectual properties owned by user", async function(){
            expect(await intellectualProperty.getPropertiesOwned(user1.address)).to.deep.equal([1n,2n]);
        });
        it("should return intellectual properties invented by specific user", async function(){
            expect(await intellectualProperty.getPropertiesInvented(user1.address)).to.deep.equal([1n,2n]);
        });
        describe("propertyVerification", function(){
            it("should return not verifier if verified by invalid user", async function(){
                await expect(intellectualProperty.propertyVerification(1,true)).to.be.revertedWith("NotVerifier");
            });
            it("should revert if verifying already verified property", async function () {
                await intellectualProperty.addVerifier(verifier.address);
                await intellectualProperty.connect(verifier).propertyVerification(1,true);
            
                await expect(
                    intellectualProperty.connect(verifier).propertyVerification(1,true)
                ).to.be.revertedWith("NotInPending");
            }); 
            it("should verify the property", async function(){
                await intellectualProperty.addVerifier(verifier.address);
                expect(await intellectualProperty.connect(verifier).propertyVerification(1,true)).to.emit(propertyStorage, "PropertyVerified").withArgs(1,true,verifier.address);
            });
            it("should return verification details", async function(){
                await intellectualProperty.addVerifier(verifier.address);
                await intellectualProperty.connect(verifier).propertyVerification(1,true);
                const verificationRecord = await intellectualProperty.getVerificationDetails(1);
                expect(verificationRecord.verifiedBy).to.equal(verifier.address);
            });
        });
        describe("transferOwnership", function(){
            it("should revert if non-owner tries to transfer", async function () {
                await intellectualProperty.addVerifier(verifier.address);
                await intellectualProperty.connect(verifier).propertyVerification(1,true);
            
                await expect(
                    intellectualProperty.connect(user2).transferOwnership(1, user2.address)
                ).to.be.revertedWith("NotOwner");
            });
            it("should revert if receiver is not registered", async function () {
                await intellectualProperty.addVerifier(verifier.address);
                await intellectualProperty.connect(verifier).propertyVerification(1,true);
            
                await expect(
                    intellectualProperty.connect(user1).transferOwnership(1, verifier.address)
                ).to.be.revertedWith("ReceiverNotRegistered");
            });
            it("shoult return invalid user if address is zero", async function(){
                const zeroAddress = await ethers.ZeroAddress;
                await expect(intellectualProperty.connect(user1).transferOwnership(1, zeroAddress)).to.be.revertedWith("InvalidReceiver");
            });
            it("should emit event after transfering property", async function(){
                await intellectualProperty.addVerifier(verifier.address);
                await intellectualProperty.connect(verifier).propertyVerification(1,true);
                expect(await intellectualProperty.connect(user1).transferOwnership(1, user2.address)).to.emit(propertyStorage, "OwnershipTransferred").withArgs(1,user1.address,user2.address);
            });
            it("should return not verified if verification failed of the property", async function(){
                await intellectualProperty.addVerifier(verifier.address);
                await intellectualProperty.connect(verifier).propertyVerification(1,false);
                await expect(intellectualProperty.connect(user1).transferOwnership(1, user2.address)).to.be.revertedWith("NotVerified");
            });
        });
    });
});
