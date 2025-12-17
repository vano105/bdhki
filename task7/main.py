import desbordante as db
import pandas as pd

def print_results_for_ucc(ucc_verifier, path_to_dataset):
    if ucc_verifier.ucc_holds():
        return

    table = pd.read_csv(path_to_dataset)

    violating_clusters = ucc_verifier.get_clusters_violating_ucc()
    cluster_num = 1
    for violating_cluster in violating_clusters:
        cluster_num+=1
        violating_series = []
        for i, row in table.iterrows():
            if i not in violating_cluster:
                continue
            violating_series.append(row)
        print(pd.DataFrame(violating_series))
    print()

def get_cluster(dataset, indexes):
  df = pd.read_csv(dataset)

  selected_rows = df.iloc[indexes]

  return selected_rows

def print_results_for_fd(verifier_fd, path_to_dataset):
  if verifier_fd.fd_holds():
      return
  highlights = verifier_fd.get_highlights()
  highlight_num = 1
  for highlight in highlights:
      highlight_num += 1
      cluster = highlight.cluster
      print(get_cluster(path_to_dataset, cluster))
  print()

ucc_verifier = db.aucc_verification.algorithms.Default()
ucc_verifier.load_data(table=("student_conference_polluted.csv", ',', True))

ucc_verifier.execute(ucc_indices=[1, 6])

print()
print_results_for_ucc(ucc_verifier, "student_conference_polluted.csv")

fd_miner = db.afd.algorithms.Default()
fd_miner.load_data(table=("student_conference_polluted.csv", ',', True))

fd_miner.execute(error=0.3)
results = []
results.append([0.3,fd_miner.get_fds()])

fd_miner.execute(error=0.01)
results.append([0.01, fd_miner.get_fds()])

fd_miner.execute(error=0)
results.append([0, fd_miner.get_fds()])

for result in results:
    print(f"FD with error = {result[0]}")
    fds = result[1]
    for fd in fds:
      print(fd)
    print()

ucc_verifier.load_data(table=("student_conference.csv", ',', True))
ucc_verifier.execute(ucc_indices=[5,6])
print_results_for_ucc(ucc_verifier, "student_conference.csv")
ucc_verifier.execute(ucc_indices=[1,6])
print_results_for_ucc(ucc_verifier, "student_conference.csv")