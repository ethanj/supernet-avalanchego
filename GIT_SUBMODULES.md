# Complete Submodule Change Workflow

## Key Points:
* Always work inside the submodule first - commit and push the submodule changes before updating the main repository
* Use descriptive commit messages for both submodule and main repository commits
* The main repository tracks specific commits - when you update a submodule, you're telling the main repo to point to a new commit hash
* Two separate pushes required - one for the submodule repository, one for the main repository

### Branch names to use:
* AvalancheGo: supernet (or create new branches from this)
* Subnet-EVM: supernet (or create new branches from this)


## For AvalancheGo changes (core/avalanchego):

1. Navigate to the submodule
```
cd core/avalanchego
git checkout supernet
git pull origin supernet
```

2. Create and checkout feature branch from supernet
```
git checkout -b feature/my-subnet-feature
```
OR create a new branch from it:
```git checkout -b feature/my-new-feature```

3. Make your changes

... edit files, add features, etc ...

4. Commit your changes in the submodule
```
git add .
git commit -m "Your descriptive commit message"
```
5. Push to your fork
```
git push origin feature/supernet-v1.13.2
```
OR push your new branch:
```git push origin feature/my-new-feature```

6. Go back to main repository
```
cd ../../
```
7. Update main repo to reference the new commit
```
git add core/avalanchego
git commit -m "Update avalanchego submodule: [describe what changed]"
```
8. Push main repository
```
git push origin phase1-part2
```

## For Subnet-EVM changes (core/subnet-evm):

1. Navigate to the submodule
```
cd core/subnet-evm
git checkout supernet
git pull origin supernet
```

2. Create and checkout feature branch from supernet
```
git checkout -b feature/my-subnet-feature
```
OR create a new branch from it:
```git checkout -b feature/my-new-feature```

3. Make your changes

... edit files, add features, etc ...

4. Commit your changes in the submodule
```
git add .
git commit -m "Your descriptive commit message"
```
5. Push to your fork
```
git push origin feature/kv-precompile
```
OR: ```git push origin feature/my-subnet-feature```

6. Go back to main repository
```
cd ../../
```
7. Update main repo to reference the new commit
```
git add core/subnet-evm
git commit -m "Update subnet-evm submodule: [describe what changed]"
```
8. Push main repository
```
git push origin phase1-part2
```
