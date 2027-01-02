# Infrastructure

Everything that runs is described in Git, and could be rebuilt from Git and a backup.

## Everywhere

For the initial setup of a private KofTwentyTwo Gitea repository, follow the
[repository rules](repositories.md#settings). They cover only the new repository.

- Nothing is changed by hand: not a server, a cluster, a firewall, a DNS record or a console setting. In
  an emergency, fix it, then put the same change in code that day.
- Every change shows its plan before it runs. Read the plan, not only the code. A plan that destroys or
  replaces something with data stops until James says yes to that item.
- The pull request carries the plan. It merges like any other change, and the pipeline applies exactly that
  plan. Agents build missing automation through review. Use a protected operations identity to
  verify the approved revision and plan, apply it, check health and return sanitized results.
  Stop on drift. Follow the reviewed rollback plan on failure.
- Applying twice changes nothing the second time. Check for drift every week.
- Pin every version: providers, images, charts, roles, operating systems.
- Try it somewhere harmless first when there is such a place. Write down how to go back before starting.
- Secrets come from the secret store at run time. Never plain text in Git, in state or in a plan.
- Names say what a thing does and where it runs. Tag everything with its owner and repository.
- Keep addresses, host names and layouts out of public repositories.

## Networks

- Closed by default. Each opening names its source, destination, port and reason.
- Separate people, servers, agents, devices and guests. Agent hosts reach the forge, the package
  registries and the internet, and nothing internal.
- Management pages and SSH are reachable only from the private network or the VPN.
- Everything speaks TLS, inside as well.

## OpenTofu

**Set up:** copy [`.tflint.hcl`](../configs/terraform/.tflint.hcl). **Check:**
`tofu fmt -check -recursive && tofu validate && tflint --recursive && trivy config .`

- Layout is what `tofu fmt` gives. Every variable and output has a description, which is its header
  comment. Add a flower box of `#` where a value needs explaining.
- State is remote, locked and encrypted. Commit the provider lock file.
- One state per thing that changes together. Build a module on the second use, not the first.
- Protect anything with data using `prevent_destroy`.

## Ansible

**Check:** `ansible-lint && ansible-playbook --syntax-check`, then a run with `--check --diff`.

- Every task has a name that reads as a sentence. Use a module before `command`; when `command` is
  needed, say what counts as changed.
- Roles do one job. Variables carry the role's name in front.
- Restart services through handlers. Hide secrets in output with `no_log`.

## Kubernetes

**Check:** `kustomize build` or `helm template`, piped to `kubeconform` and `trivy config`.

- The cluster follows Git through the GitOps controller. `kubectl` is for looking.
- Use Kustomize overlays for differences between environments. Use Helm for other people's software.
- Every workload sets requests, a memory limit, readiness and liveness checks, and runs as a normal user
  with a read-only file system and no extra privileges.
- Every namespace starts closed to network traffic.
- Images are named by digest. Two copies or more for anything that must stay up, with a disruption
  budget.

## Containers

**Check:** `hadolint` and `trivy image`.

- Build in one stage, run in another. The final image has the program and nothing to build it with.
- Pin the base image by digest. Run as a normal user. One process, logging to standard output.
- Copy the lock file and install before copying the source, so rebuilds are fast.
- No secrets in a layer, an argument or a variable.

## Nix

**Check:** `nix flake check`

- Layout is what the flake's formatter gives. Commit `flake.lock` and update it on its own.
- One module per tool, turned on by the machines that want it.
- Nothing secret in a Nix file; the store can be read by every user on the machine.

## Backups and recovery

- Three copies, on two kinds of storage, with one somewhere else that the main systems can't delete.
- Repositories, databases, the secret store, tofu state and agent history are all included.
- Alert when a backup is missing, not only when it fails.
- Restore one for real every year, time it and write down what was wrong with the instructions.

## Watching it

Every service and host reports whether it is up, how full it is and when its certificate ends. An alert
means a person must act, says what to do, and goes to one place. Delete alerts nobody acts on.
