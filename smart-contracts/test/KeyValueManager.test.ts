import { expect } from "chai";
import { ethers } from "hardhat";
import { KeyValueManager } from "../typechain-types";
import { SignerWithAddress } from "@nomicfoundation/hardhat-ethers/signers";
import { loadFixture } from "@nomicfoundation/hardhat-network-helpers";

describe("KeyValueManager", function () {
  let keyValueManager: KeyValueManager;
  let admin: SignerWithAddress;
  let writer: SignerWithAddress;
  let reader: SignerWithAddress;
  let unauthorized: SignerWithAddress;

  // Test constants
  const TEST_KEY = ethers.keccak256(ethers.toUtf8Bytes("test-key"));
  const TEST_VALUE = ethers.toUtf8Bytes("test-value");
  const LARGE_VALUE = new Uint8Array(33 * 1024); // 33KB - should fail
  const MAX_VALUE = new Uint8Array(32 * 1024); // 32KB - should pass

  async function deployKeyValueManagerFixture() {
    const [admin, writer, reader, unauthorized] = await ethers.getSigners();

    const KeyValueManagerFactory = await ethers.getContractFactory("KeyValueManager");
    const keyValueManager = await KeyValueManagerFactory.deploy(admin.address);

    // Grant roles
    await keyValueManager.grantRole(await keyValueManager.WRITER_ROLE(), writer.address);
    await keyValueManager.grantRole(await keyValueManager.READER_ROLE(), reader.address);

    return { keyValueManager, admin, writer, reader, unauthorized };
  }

  beforeEach(async function () {
    const fixture = await loadFixture(deployKeyValueManagerFixture);
    keyValueManager = fixture.keyValueManager;
    admin = fixture.admin;
    writer = fixture.writer;
    reader = fixture.reader;
    unauthorized = fixture.unauthorized;
  });

  describe("Deployment", function () {
    it("Should set the correct admin", async function () {
      expect(await keyValueManager.hasRole(await keyValueManager.ADMIN_ROLE(), admin.address)).to.be.true;
    });

    it("Should grant all roles to admin", async function () {
      const adminRole = await keyValueManager.ADMIN_ROLE();
      const writerRole = await keyValueManager.WRITER_ROLE();
      const readerRole = await keyValueManager.READER_ROLE();

      expect(await keyValueManager.hasRole(adminRole, admin.address)).to.be.true;
      expect(await keyValueManager.hasRole(writerRole, admin.address)).to.be.true;
      expect(await keyValueManager.hasRole(readerRole, admin.address)).to.be.true;
    });

    it("Should have correct version", async function () {
      expect(await keyValueManager.version()).to.equal("1.0.0");
    });
  });

  describe("Access Control", function () {
    it("Should allow admin to grant roles", async function () {
      const newUser = unauthorized;
      const writerRole = await keyValueManager.WRITER_ROLE();

      await expect(keyValueManager.connect(admin).grantRole(writerRole, newUser.address))
        .to.emit(keyValueManager, "AccessGranted")
        .withArgs(newUser.address, writerRole);

      expect(await keyValueManager.hasRole(writerRole, newUser.address)).to.be.true;
    });

    it("Should allow admin to revoke roles", async function () {
      const writerRole = await keyValueManager.WRITER_ROLE();

      await expect(keyValueManager.connect(admin).revokeRole(writerRole, writer.address))
        .to.emit(keyValueManager, "AccessRevoked")
        .withArgs(writer.address, writerRole);

      expect(await keyValueManager.hasRole(writerRole, writer.address)).to.be.false;
    });

    it("Should not allow non-admin to grant roles", async function () {
      const writerRole = await keyValueManager.WRITER_ROLE();

      await expect(
        keyValueManager.connect(unauthorized).grantRole(writerRole, unauthorized.address)
      ).to.be.revertedWithCustomError(keyValueManager, "AccessControlUnauthorizedAccount");
    });
  });

  describe("Set Function", function () {
    it("Should allow writer to set key-value pair", async function () {
      await expect(keyValueManager.connect(writer).set(TEST_KEY, TEST_VALUE))
        .to.emit(keyValueManager, "KeySet")
        .withArgs(TEST_KEY, ethers.keccak256(TEST_VALUE), writer.address);
    });

    it("Should not allow non-writer to set key-value pair", async function () {
      await expect(
        keyValueManager.connect(unauthorized).set(TEST_KEY, TEST_VALUE)
      ).to.be.revertedWithCustomError(keyValueManager, "AccessControlUnauthorizedAccount");
    });

    it("Should reject empty key", async function () {
      const emptyKey = ethers.ZeroHash;
      await expect(
        keyValueManager.connect(writer).set(emptyKey, TEST_VALUE)
      ).to.be.revertedWithCustomError(keyValueManager, "InvalidKey");
    });

    it("Should reject value that is too large", async function () {
      await expect(
        keyValueManager.connect(writer).set(TEST_KEY, LARGE_VALUE)
      ).to.be.revertedWithCustomError(keyValueManager, "ValueTooLarge");
    });

    it("Should accept maximum size value", async function () {
      await expect(keyValueManager.connect(writer).set(TEST_KEY, MAX_VALUE))
        .to.not.be.reverted;
    });

    it("Should not allow setting when paused", async function () {
      await keyValueManager.connect(admin).pause();
      
      await expect(
        keyValueManager.connect(writer).set(TEST_KEY, TEST_VALUE)
      ).to.be.revertedWithCustomError(keyValueManager, "EnforcedPause");
    });
  });

  describe("Get Function", function () {
    beforeEach(async function () {
      // Set a test value
      await keyValueManager.connect(writer).set(TEST_KEY, TEST_VALUE);
    });

    it("Should allow reader to get value", async function () {
      const result = await keyValueManager.connect(reader).get(TEST_KEY);
      expect(result).to.equal(ethers.hexlify(TEST_VALUE));
    });

    it("Should not allow non-reader to get value", async function () {
      await expect(
        keyValueManager.connect(unauthorized).get(TEST_KEY)
      ).to.be.revertedWithCustomError(keyValueManager, "AccessControlUnauthorizedAccount");
    });

    it("Should reject empty key", async function () {
      const emptyKey = ethers.ZeroHash;
      await expect(
        keyValueManager.connect(reader).get(emptyKey)
      ).to.be.revertedWithCustomError(keyValueManager, "InvalidKey");
    });
  });

  describe("Exists Function", function () {
    beforeEach(async function () {
      await keyValueManager.connect(writer).set(TEST_KEY, TEST_VALUE);
    });

    it("Should return true for existing key", async function () {
      const exists = await keyValueManager.connect(reader).exists(TEST_KEY);
      expect(exists).to.be.true;
    });

    it("Should return false for non-existing key", async function () {
      const nonExistentKey = ethers.keccak256(ethers.toUtf8Bytes("non-existent"));
      const exists = await keyValueManager.connect(reader).exists(nonExistentKey);
      expect(exists).to.be.false;
    });

    it("Should not allow non-reader to check existence", async function () {
      await expect(
        keyValueManager.connect(unauthorized).exists(TEST_KEY)
      ).to.be.revertedWithCustomError(keyValueManager, "AccessControlUnauthorizedAccount");
    });
  });

  describe("Delete Function", function () {
    beforeEach(async function () {
      await keyValueManager.connect(writer).set(TEST_KEY, TEST_VALUE);
    });

    it("Should allow writer to delete existing key", async function () {
      await expect(keyValueManager.connect(writer).deleteKey(TEST_KEY))
        .to.emit(keyValueManager, "KeyDeleted")
        .withArgs(TEST_KEY, writer.address);

      const exists = await keyValueManager.connect(reader).exists(TEST_KEY);
      expect(exists).to.be.false;
    });

    it("Should not allow non-writer to delete key", async function () {
      await expect(
        keyValueManager.connect(unauthorized).deleteKey(TEST_KEY)
      ).to.be.revertedWithCustomError(keyValueManager, "AccessControlUnauthorizedAccount");
    });

    it("Should reject deletion of non-existent key", async function () {
      const nonExistentKey = ethers.keccak256(ethers.toUtf8Bytes("non-existent"));
      await expect(
        keyValueManager.connect(writer).deleteKey(nonExistentKey)
      ).to.be.revertedWithCustomError(keyValueManager, "KeyNotFound");
    });

    it("Should not allow deletion when paused", async function () {
      await keyValueManager.connect(admin).pause();
      
      await expect(
        keyValueManager.connect(writer).deleteKey(TEST_KEY)
      ).to.be.revertedWithCustomError(keyValueManager, "EnforcedPause");
    });
  });

  describe("Batch Operations", function () {
    it("Should allow batch setting of multiple key-value pairs", async function () {
      const pairs = [
        { key: ethers.keccak256(ethers.toUtf8Bytes("key1")), value: ethers.toUtf8Bytes("value1") },
        { key: ethers.keccak256(ethers.toUtf8Bytes("key2")), value: ethers.toUtf8Bytes("value2") },
        { key: ethers.keccak256(ethers.toUtf8Bytes("key3")), value: ethers.toUtf8Bytes("value3") }
      ];

      await expect(keyValueManager.connect(writer).batchSet(pairs))
        .to.emit(keyValueManager, "BatchOperation")
        .withArgs(writer.address, pairs.length);

      // Verify all keys were set
      for (const pair of pairs) {
        const exists = await keyValueManager.connect(reader).exists(pair.key);
        expect(exists).to.be.true;
      }
    });

    it("Should reject empty batch", async function () {
      await expect(
        keyValueManager.connect(writer).batchSet([])
      ).to.be.revertedWithCustomError(keyValueManager, "InvalidBatchSize");
    });

    it("Should reject batch that is too large", async function () {
      const largeBatch = Array(101).fill({
        key: TEST_KEY,
        value: TEST_VALUE
      });

      await expect(
        keyValueManager.connect(writer).batchSet(largeBatch)
      ).to.be.revertedWithCustomError(keyValueManager, "InvalidBatchSize");
    });
  });

  describe("Pausable Functionality", function () {
    it("Should allow admin to pause and unpause", async function () {
      await expect(keyValueManager.connect(admin).pause())
        .to.emit(keyValueManager, "Paused")
        .withArgs(admin.address);

      expect(await keyValueManager.paused()).to.be.true;

      await expect(keyValueManager.connect(admin).unpause())
        .to.emit(keyValueManager, "Unpaused")
        .withArgs(admin.address);

      expect(await keyValueManager.paused()).to.be.false;
    });

    it("Should not allow non-admin to pause", async function () {
      await expect(
        keyValueManager.connect(unauthorized).pause()
      ).to.be.revertedWithCustomError(keyValueManager, "AccessControlUnauthorizedAccount");
    });
  });

  describe("Gas Optimization", function () {
    it("Should have reasonable gas costs for basic operations", async function () {
      const tx = await keyValueManager.connect(writer).set(TEST_KEY, TEST_VALUE);
      const receipt = await tx.wait();
      
      // Gas usage should be reasonable (adjust based on actual measurements)
      expect(receipt?.gasUsed).to.be.lessThan(200000);
    });
  });
});
