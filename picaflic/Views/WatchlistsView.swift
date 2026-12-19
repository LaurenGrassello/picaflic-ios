import SwiftUI

struct WatchlistsView: View {
    @EnvironmentObject var authStore: AuthStore

    private let watchlistService = WatchlistService()
    private let friendsService = FriendsService()
    private let personalService = PersonalWatchlistService()

    @State private var watchlists: [WatchlistSummary] = []
    @State private var personalWatchlists: [PersonalWatchlist] = []
    @State private var acceptedFriends: [FriendUser] = []
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showCreateGroupSheet = false
    @State private var showCreatePersonalSheet = false
    @State private var newPersonalName = ""
    @State private var isCreatingPersonal = false
    @State private var showCreateMenu = false
    @State private var membersPopover: WatchlistSummary? = nil
    @State private var receivedShares: [PersonalWatchlistShare] = []
    @State private var respondingShareId: Int? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color("BrandCharcoal").ignoresSafeArea()

                VStack(spacing: 0) {
                    headerView

                    if isLoading {
                        Spacer()
                        ProgressView("Loading watchlists...")
                            .tint(Color("BrandSand"))
                            .foregroundStyle(Color("BrandSand"))
                        Spacer()
                    } else if !errorMessage.isEmpty {
                        Spacer()
                        Text(errorMessage)
                            .foregroundStyle(Color("BrandRust"))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 20) {

                                // MARK: - Personal Watchlists Block
                                VStack(spacing: 0) {
                                    // Block header
                                    HStack {
                                        Text("Your Watchlist")
                                            .font(.headline.weight(.bold))
                                            .foregroundStyle(.white)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(Color("BrandTeal"))
                                    .clipShape(RoundedRectangle(cornerRadius: 14).corners([.topLeft, .topRight]))

                                    // Block content
                                    VStack(spacing: 0) {
                                        // Liked Movies — always present, backed by your like preferences
                                        NavigationLink {
                                            LikedMoviesView()
                                                .environmentObject(authStore)
                                        } label: {
                                            HStack(spacing: 10) {
                                                ZStack {
                                                    Image(systemName: "heart.fill")
                                                        .font(.system(size: 14, weight: .bold))
                                                        .foregroundStyle(Color("BrandRust"))
                                                    Image(systemName: "heart.fill")
                                                        .font(.system(size: 11, weight: .bold))
                                                        .foregroundStyle(Color("BrandGold"))
                                                }
                                                .frame(width: 20, height: 20)

                                                Text("Liked Movies")
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundStyle(Color("BrandGold"))

                                                Spacer()

                                                Image(systemName: "chevron.right")
                                                    .font(.caption)
                                                    .foregroundStyle(.white.opacity(0.3))
                                            }
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 14)
                                        }
                                        .buttonStyle(.plain)

                                        Divider()
                                            .background(Color.white.opacity(0.08))
                                            .padding(.horizontal, 16)

                                        if personalWatchlists.isEmpty {
                                            Text("No personal watchlists yet. Tap + to create one.")
                                                .font(.subheadline)
                                                .foregroundStyle(.white.opacity(0.5))
                                                .padding(16)
                                        } else {
                                            ForEach(personalWatchlists) { wl in
                                                NavigationLink {
                                                    PersonalWatchlistDetailView(
                                                        watchlist: wl,
                                                        onUpdated: { Task { await loadPersonalWatchlists() } },
                                                        onDeleted: { Task { await loadPersonalWatchlists() } }
                                                    )
                                                    .environmentObject(authStore)
                                                } label: {
                                                    HStack(spacing: 10) {
                                                        Image("EyeballGraphic")
                                                            .resizable()
                                                            .scaledToFit()
                                                            .frame(width: 20, height: 20)

                                                        Text(wl.name)
                                                            .font(.subheadline.weight(.semibold))
                                                            .foregroundStyle(Color("BrandGold"))

                                                        Spacer()

                                                        Image(systemName: "chevron.right")
                                                            .font(.caption)
                                                            .foregroundStyle(.white.opacity(0.3))
                                                    }
                                                    .padding(.horizontal, 16)
                                                    .padding(.vertical, 14)
                                                }
                                                .buttonStyle(.plain)

                                                if wl.id != personalWatchlists.last?.id {
                                                    Divider()
                                                        .background(Color.white.opacity(0.08))
                                                        .padding(.horizontal, 16)
                                                }
                                            }
                                        }
                                    }
                                    .background(Color.white.opacity(0.05))
                                    .clipShape(RoundedRectangle(cornerRadius: 14).corners([.bottomLeft, .bottomRight]))
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                                )

                                // MARK: - Shared With You Block
                                if !receivedShares.isEmpty {
                                    VStack(spacing: 0) {
                                        HStack {
                                            Text("Shared With You")
                                                .font(.headline.weight(.bold))
                                                .foregroundStyle(.white)
                                            Spacer()
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 12)
                                        .background(Color("BrandTeal"))
                                        .clipShape(RoundedRectangle(cornerRadius: 14).corners([.topLeft, .topRight]))

                                        VStack(spacing: 0) {
                                            ForEach(receivedShares) { share in
                                                if share.status == "pending" {
                                                    HStack(spacing: 10) {
                                                        VStack(alignment: .leading, spacing: 2) {
                                                            Text(share.watchlist_name)
                                                                .font(.subheadline.weight(.semibold))
                                                                .foregroundStyle(Color("BrandGold"))
                                                            Text("from \(share.owner_display_name)")
                                                                .font(.caption)
                                                                .foregroundStyle(.white.opacity(0.6))
                                                        }
                                                        Spacer()

                                                        if respondingShareId == share.share_id {
                                                            ProgressView().tint(Color("BrandSand"))
                                                        } else {
                                                            Button {
                                                                Task { await respond(to: share, accept: false) }
                                                            } label: {
                                                                Image(systemName: "xmark")
                                                                    .font(.caption.weight(.bold))
                                                                    .foregroundStyle(.white)
                                                                    .frame(width: 30, height: 30)
                                                                    .background(Color("BrandRust"))
                                                                    .clipShape(Circle())
                                                            }
                                                            .buttonStyle(.plain)

                                                            Button {
                                                                Task { await respond(to: share, accept: true) }
                                                            } label: {
                                                                Image(systemName: "checkmark")
                                                                    .font(.caption.weight(.bold))
                                                                    .foregroundStyle(.white)
                                                                    .frame(width: 30, height: 30)
                                                                    .background(Color("BrandGold"))
                                                                    .clipShape(Circle())
                                                            }
                                                            .buttonStyle(.plain)
                                                        }
                                                    }
                                                    .padding(.horizontal, 16)
                                                    .padding(.vertical, 14)
                                                } else {
                                                    NavigationLink {
                                                        SharedWatchlistDetailView(share: share)
                                                            .environmentObject(authStore)
                                                    } label: {
                                                        HStack(spacing: 10) {
                                                            Image("EyeballGraphic")
                                                                .resizable()
                                                                .scaledToFit()
                                                                .frame(width: 20, height: 20)

                                                            VStack(alignment: .leading, spacing: 2) {
                                                                Text(share.watchlist_name)
                                                                    .font(.subheadline.weight(.semibold))
                                                                    .foregroundStyle(Color("BrandGold"))
                                                                Text("from \(share.owner_display_name)")
                                                                    .font(.caption)
                                                                    .foregroundStyle(.white.opacity(0.6))
                                                            }

                                                            Spacer()

                                                            if share.match_count > 0 {
                                                                Text("\(share.match_count) match\(share.match_count == 1 ? "" : "es")")
                                                                    .font(.caption.weight(.semibold))
                                                                    .foregroundStyle(Color("BrandGold"))
                                                                    .padding(.horizontal, 8)
                                                                    .padding(.vertical, 4)
                                                                    .background(Color("BrandGold").opacity(0.15))
                                                                    .clipShape(Capsule())
                                                            }

                                                            Image(systemName: "chevron.right")
                                                                .font(.caption)
                                                                .foregroundStyle(.white.opacity(0.3))
                                                        }
                                                        .padding(.horizontal, 16)
                                                        .padding(.vertical, 14)
                                                    }
                                                    .buttonStyle(.plain)
                                                }

                                                if share.id != receivedShares.last?.id {
                                                    Divider()
                                                        .background(Color.white.opacity(0.08))
                                                        .padding(.horizontal, 16)
                                                }
                                            }
                                        }
                                        .background(Color.white.opacity(0.05))
                                        .clipShape(RoundedRectangle(cornerRadius: 14).corners([.bottomLeft, .bottomRight]))
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                                    )
                                }

                                // MARK: - Group Watchlists Block
                                VStack(spacing: 0) {
                                    // Block header
                                    HStack {
                                        Text("Watch with Friends")
                                            .font(.headline.weight(.bold))
                                            .foregroundStyle(.white)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(Color("BrandTeal"))
                                    .clipShape(RoundedRectangle(cornerRadius: 14).corners([.topLeft, .topRight]))

                                    // Block content
                                    VStack(spacing: 0) {
                                        if watchlists.isEmpty {
                                            Text("No group watchlists yet. Tap + to create one with friends.")
                                                .font(.subheadline)
                                                .foregroundStyle(.white.opacity(0.5))
                                                .padding(16)
                                        } else {
                                            ForEach(watchlists) { watchlist in
                                                NavigationLink {
                                                    WatchlistDetailView(
                                                        watchlistId: watchlist.id,
                                                        watchlistName: watchlist.name,
                                                        createdBy: watchlist.created_by,
                                                        onUpdated: { Task { await loadWatchlists() } },
                                                        onDeleted: { Task { await loadWatchlists() } }
                                                    )
                                                    .environmentObject(authStore)
                                                } label: {
                                                    HStack(spacing: 10) {
                                                        Image("EyeballGraphic")
                                                            .resizable()
                                                            .scaledToFit()
                                                            .frame(width: 20, height: 20)

                                                        Text(watchlist.name)
                                                            .font(.subheadline.weight(.semibold))
                                                            .foregroundStyle(Color("BrandGold"))
                                                            .lineLimit(1)

                                                        Spacer()

                                                        // Member count — long press to see names
                                                        Button {
                                                            membersPopover = watchlist
                                                        } label: {
                                                            Text(memberLabel(watchlist))
                                                                .font(.caption.weight(.semibold))
                                                                .foregroundStyle(Color("BrandGold"))
                                                                .padding(.horizontal, 8)
                                                                .padding(.vertical, 4)
                                                                .background(Color("BrandGold").opacity(0.15))
                                                                .clipShape(Capsule())
                                                        }
                                                        .buttonStyle(.plain)

                                                        Image(systemName: "chevron.right")
                                                            .font(.caption)
                                                            .foregroundStyle(.white.opacity(0.3))
                                                    }
                                                    .padding(.horizontal, 16)
                                                    .padding(.vertical, 14)
                                                }
                                                .buttonStyle(.plain)

                                                if watchlist.id != watchlists.last?.id {
                                                    Divider()
                                                        .background(Color.white.opacity(0.08))
                                                        .padding(.horizontal, 16)
                                                }
                                            }
                                        }
                                    }
                                    .background(Color.white.opacity(0.05))
                                    .clipShape(RoundedRectangle(cornerRadius: 14).corners([.bottomLeft, .bottomRight]))
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                                )
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 16)
                            .padding(.bottom, 24)
                        }
                    }
                }
            }
            .task {
                if watchlists.isEmpty && personalWatchlists.isEmpty {
                    await refreshAll()
                }
            }
            .refreshable {
                await refreshAll()
            }
            .sheet(isPresented: $showCreateGroupSheet) {
                CreateWatchlistSheetView(
                    friends: acceptedFriends,
                    onCreated: {
                        await refreshAll()
                    }
                )
                .environmentObject(authStore)
            }
            .sheet(isPresented: $showCreatePersonalSheet) {
                createPersonalWatchlistSheet
            }
            .sheet(isPresented: $showCreateMenu) {
                BrandActionSheet(
                    title: "New Watchlist",
                    options: [
                        BrandActionSheetOption(title: "Personal Watchlist", systemImage: "person.fill") {
                            showCreateMenu = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                showCreatePersonalSheet = true
                            }
                        },
                        BrandActionSheetOption(title: "Friends Watchlist", systemImage: "person.2.fill") {
                            showCreateMenu = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                showCreateGroupSheet = true
                            }
                        },
                    ],
                    onCancel: { showCreateMenu = false }
                )
            }
            .alert(
                membersPopover?.name ?? "",
                isPresented: Binding(
                    get: { membersPopover != nil },
                    set: { if !$0 { membersPopover = nil } }
                )
            ) {
                Button("Done", role: .cancel) { membersPopover = nil }
            } message: {
                if let wl = membersPopover {
                    Text(wl.member_names.isEmpty
                         ? "No other members yet."
                         : wl.member_names.joined(separator: ", "))
                }
            }
        }
    }

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: 12) {
            Image("EyeballGraphic")
                .resizable()
                .scaledToFit()
                .frame(width: 72, height: 72)

            HStack {
                Text("Watchlists")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Color("BrandSand"))

                Spacer()

                // + menu
                Button {
                    showCreateMenu = true
                } label: {
                    Image(systemName: "plus")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Color("BrandGold"))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 20)

            Text("Select a watchlist to find a movie!")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    // MARK: - Helpers

    private func memberLabel(_ wl: WatchlistSummary) -> String {
        if wl.member_names.isEmpty { return "" }
        if wl.member_names.count == 1 { return "@\(wl.member_names[0])" }
        return "@\(wl.member_names[0]), +\(wl.member_names.count - 1)"
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(Color("BrandTeal"))
    }

    // MARK: - Personal Watchlist Sheet

    private var createPersonalWatchlistSheet: some View {
        NavigationStack {
            ZStack {
                Color("BrandCharcoal").ignoresSafeArea()
                VStack(spacing: 20) {
                    TextField("Watchlist name", text: $newPersonalName)
                        .foregroundStyle(.white)
                        .padding()
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal, 20)

                    Button {
                        Task {
                            guard let token = authStore.accessToken else { return }
                            let name = newPersonalName.trimmingCharacters(in: .whitespaces)
                            guard !name.isEmpty else { return }
                            isCreatingPersonal = true
                            do {
                                _ = try await personalService.createWatchlist(token: token, name: name)
                                newPersonalName = ""
                                showCreatePersonalSheet = false
                                await loadPersonalWatchlists()
                            } catch {
                                print("CREATE PERSONAL WATCHLIST ERROR:", error)
                            }
                            isCreatingPersonal = false
                        }
                    } label: {
                        Group {
                            if isCreatingPersonal {
                                ProgressView().tint(.white)
                            } else {
                                Text("Create Watchlist")
                                    .font(.headline.weight(.semibold))
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color("BrandGold"))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(newPersonalName.trimmingCharacters(in: .whitespaces).isEmpty || isCreatingPersonal)
                    .padding(.horizontal, 20)

                    Spacer()
                }
                .padding(.top, 24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("New Personal Watchlist")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color("BrandGold"))
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showCreatePersonalSheet = false
                    } label: {
                        Text("Cancel")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color("BrandTeal"))
                    }
                }
            }
        }
        .presentationDetents([.height(280)])
    }

    // MARK: - Personal Watchlist Card

    private func personalWatchlistCard(_ wl: PersonalWatchlist) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(wl.name)
                .font(.headline.weight(.bold))
                .foregroundStyle(Color("BrandSand"))
            HStack {
                Label("\(wl.movie_count) movies", systemImage: "film")
                    .font(.subheadline)
                    .foregroundStyle(Color("BrandTeal"))
                Spacer()
                Text("Open")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("BrandGold"))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    // MARK: - Data

    private func refreshAll() async {
        isLoading = true
        await loadWatchlists()
        await loadPersonalWatchlists()
        await loadReceivedShares()
        await loadAcceptedFriends()
        isLoading = false
    }

    private func loadReceivedShares() async {
        guard let token = authStore.accessToken else { return }
        do {
            receivedShares = try await personalService.fetchReceivedShares(token: token)
        } catch {
            print("LOAD RECEIVED SHARES ERROR:", error)
        }
    }

    private func respond(to share: PersonalWatchlistShare, accept: Bool) async {
        guard let token = authStore.accessToken else { return }
        respondingShareId = share.share_id
        do {
            if accept {
                try await personalService.acceptShare(token: token, shareId: share.share_id)
            } else {
                try await personalService.declineShare(token: token, shareId: share.share_id)
            }
            await loadReceivedShares()
        } catch {
            print("RESPOND TO SHARE ERROR:", error)
        }
        respondingShareId = nil
    }

    private func loadWatchlists() async {
        guard let token = authStore.accessToken else { return }
        do {
            watchlists = try await watchlistService.fetchWatchlists(token: token)
        } catch {
            errorMessage = error.localizedDescription
            print("LOAD WATCHLISTS ERROR:", error)
        }
    }

    private func loadPersonalWatchlists() async {
        guard let token = authStore.accessToken else { return }
        do {
            personalWatchlists = try await personalService.fetchWatchlists(token: token)
        } catch {
            print("LOAD PERSONAL WATCHLISTS ERROR:", error)
        }
    }

    private func loadAcceptedFriends() async {
        guard let token = authStore.accessToken else { return }
        do {
            let response = try await friendsService.fetchFriends(token: token)
            acceptedFriends = response.friends
        } catch {
            print("LOAD FRIENDS ERROR:", error)
        }
    }
}

#Preview {
    WatchlistsView()
        .environmentObject(AuthStore())
}
