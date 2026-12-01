package com.instagram.android;

import android.app.Activity;
import android.graphics.Color;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ListView;
import android.widget.TextView;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.viewpager2.widget.ViewPager2;

/** Test stand-in for a Reels app: a full-screen vertical pager, a feed list, tabs and a comments sheet. */
public class MainActivity extends Activity {
    private ViewPager2 pager;
    private RecyclerView feed;
    private ListView comments;
    private TextView feedTab, reelsTab;

    private int dp(int v) { return (int) (v * getResources().getDisplayMetrics().density); }

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        FrameLayout content = new FrameLayout(this);
        col.addView(content, new LinearLayout.LayoutParams(-1, 0, 1f));

        pager = new ViewPager2(this);
        pager.setId(R.id.clips_viewer_view_pager);
        pager.setOrientation(ViewPager2.ORIENTATION_VERTICAL);
        pager.setAdapter(new PagerAdapter());
        content.addView(pager, new FrameLayout.LayoutParams(-1, -1));

        feed = new RecyclerView(this);
        feed.setId(R.id.feed_list);
        feed.setLayoutManager(new LinearLayoutManager(this));
        feed.setAdapter(new FeedAdapter());
        feed.setVisibility(View.GONE);
        content.addView(feed, new FrameLayout.LayoutParams(-1, -1));

        comments = new ListView(this);
        comments.setId(R.id.comment_sheet_list);
        String[] rows = new String[60];
        for (int i = 0; i < rows.length; i++) rows[i] = "comment " + i;
        comments.setAdapter(new ArrayAdapter<>(this, android.R.layout.simple_list_item_1, rows));
        comments.setBackgroundColor(Color.WHITE);
        comments.setVisibility(View.GONE);
        FrameLayout.LayoutParams cp = new FrameLayout.LayoutParams(-1, dp(420), Gravity.BOTTOM);
        content.addView(comments, cp);

        LinearLayout bar = new LinearLayout(this);
        bar.setOrientation(LinearLayout.HORIZONTAL);
        bar.setBackgroundColor(Color.WHITE);
        feedTab = tab("Home", R.id.feed_tab);
        reelsTab = tab("Reels", R.id.clips_tab);
        TextView comm = tab("Comments", View.NO_ID);
        bar.addView(feedTab, new LinearLayout.LayoutParams(0, dp(56), 1f));
        bar.addView(reelsTab, new LinearLayout.LayoutParams(0, dp(56), 1f));
        bar.addView(comm, new LinearLayout.LayoutParams(0, dp(56), 1f));
        col.addView(bar, new LinearLayout.LayoutParams(-1, dp(56)));
        feedTab.setOnClickListener(v -> select(false));
        reelsTab.setOnClickListener(v -> select(true));
        comm.setOnClickListener(v -> comments.setVisibility(comments.getVisibility() == View.GONE ? View.VISIBLE : View.GONE));
        setContentView(col);
        select(true);
    }

    private TextView tab(String label, int id) {
        TextView t = new TextView(this);
        t.setText(label);
        t.setGravity(Gravity.CENTER);
        t.setTextSize(16);
        if (id != View.NO_ID) t.setId(id);
        return t;
    }

    private void select(boolean reels) {
        reelsTab.setSelected(reels);
        feedTab.setSelected(!reels);
        reelsTab.setTextColor(reels ? Color.BLACK : Color.GRAY);
        feedTab.setTextColor(!reels ? Color.BLACK : Color.GRAY);
        pager.setVisibility(reels ? View.VISIBLE : View.GONE);
        feed.setVisibility(reels ? View.GONE : View.VISIBLE);
    }

    private class PagerAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {
        @NonNull @Override public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup p, int t) {
            TextView v = new TextView(MainActivity.this);
            v.setLayoutParams(new ViewGroup.LayoutParams(-1, -1));
            v.setGravity(Gravity.CENTER);
            v.setTextSize(40);
            v.setTextColor(Color.WHITE);
            return new RecyclerView.ViewHolder(v) {};
        }
        @Override public void onBindViewHolder(@NonNull RecyclerView.ViewHolder h, int i) {
            TextView v = (TextView) h.itemView;
            v.setText("Reel " + i);
            v.setBackgroundColor(Color.HSVToColor(new float[]{(i * 47) % 360, 0.6f, 0.7f}));
        }
        @Override public int getItemCount() { return 50; }
    }

    private class FeedAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {
        @NonNull @Override public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup p, int t) {
            TextView v = new TextView(MainActivity.this);
            v.setLayoutParams(new ViewGroup.LayoutParams(-1, dp(420)));
            v.setGravity(Gravity.CENTER);
            v.setTextSize(24);
            return new RecyclerView.ViewHolder(v) {};
        }
        @Override public void onBindViewHolder(@NonNull RecyclerView.ViewHolder h, int i) {
            TextView v = (TextView) h.itemView;
            v.setText("Post " + i);
            v.setBackgroundColor(Color.HSVToColor(new float[]{(i * 31) % 360, 0.25f, 0.95f}));
        }
        @Override public int getItemCount() { return 80; }
    }
}
